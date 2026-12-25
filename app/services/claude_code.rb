require "open3"

# Asks Claude through Claude Code, the command line program, so that requests count toward the Claude
# plan its owner is signed in with on this computer.
#
# Anthropic allows that for the owner's own use only. An app that other people use needs an API key
# instead, so config.x.claude_plan is on in development and nowhere else.
# https://code.claude.com/docs/en/legal-and-compliance
class ClaudeCode
  # The message is written for the person who asked for a post.
  class Error < StandardError; end

  Answer = Struct.new(:data, :model, :input_tokens, :output_tokens, keyword_init: true)

  TIME_LIMIT = 60 # seconds. Four posts take about 10.

  LOCAL_ONLY = "Claude writes posts only while this app runs on your own computer."
  NOT_INSTALLED = "Claude Code isn't installed on this computer. Install it, then sign in with your Claude account."
  SIGNED_OUT = "Claude Code isn't signed in with a Claude plan. Run “claude auth login” in a terminal, then try again."
  TOO_SLOW = "Claude took too long to answer. Try again in a moment."
  NO_ANSWER = "Claude Code stopped without an answer. If that keeps happening, run “claude update” in a terminal."
  NO_TEXT = "Claude didn't send a usable text. Try again, or change your notes."

  # All that the program gets to see of this app's environment. API keys stay out above all:
  # Claude Code would use them instead of the plan, and they are billed.
  ENVIRONMENT = %w[HOME USER CLAUDE_CONFIG_DIR HTTP_PROXY HTTPS_PROXY NO_PROXY NODE_EXTRA_CA_CERTS].freeze

  # Claude only writes: no tools, and none of the plugins, hooks and instructions set up on this computer.
  # Don't use --bare for that, because it ignores the plan's sign-in. Anthropic wants to make it the
  # default for --print one day. If every request then says it isn't signed in, turn it off here.
  WRITING_ONLY = [ "--tools", "", "--safe-mode", "--setting-sources", "", "--strict-mcp-config", "--disable-slash-commands", "--no-session-persistence" ].freeze

  class << self
    # The plan that is signed in, such as "Max". Raises an Error when Claude can't be asked right now.
    def plan
      raise Error, LOCAL_ONLY unless Rails.configuration.x.claude_plan

      status = run("auth", "status")
      raise Error, SIGNED_OUT unless status["authMethod"] == "claude.ai" # "none", or "api_key", which is billed

      status["subscriptionType"].to_s.titleize
    end

    # schema: the JSON schema that the answer's data follows
    def ask(prompt, instructions:, schema:, model:)
      plan
      result = run("--print", "--model", model, "--effort", "medium", "--system-prompt", instructions,
        "--output-format", "json", "--json-schema", schema.to_json, *WRITING_ONLY, input: prompt)
      raise Error, explain(result) if result["is_error"] || result["structured_output"].nil?

      usage = result.fetch("usage")
      Answer.new(
        data: result["structured_output"],
        model: result["modelUsage"].to_h.max_by { |_, used| used["outputTokens"] }&.first || model,
        input_tokens: usage.values_at("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens").sum(&:to_i),
        output_tokens: usage["output_tokens"].to_i
      )
    end

    private

    # Runs the program in an empty folder and returns the JSON it prints.
    def run(*arguments, input: "")
      Dir.mktmpdir do |folder|
        Open3.popen2(environment, "claude", *arguments, chdir: folder, pgroup: true, unsetenv_others: true) do |stdin, stdout, process|
          output = Thread.new do
            stdin.write(input)
            stdin.close
            stdout.read
          end
          output.report_on_exception = false

          unless output.join(TIME_LIMIT)
            Process.kill(:KILL, -process.pid)
            raise Error, TOO_SLOW
          end
          JSON.parse(output.value)
        end
      end
    rescue Errno::ENOENT, Errno::EACCES
      raise Error, NOT_INSTALLED
    rescue Errno::EPIPE, JSON::ParserError => error
      Rails.logger.error "Claude Code stopped without an answer: #{error.message.truncate(500)}"
      raise Error, NO_ANSWER
    end

    def environment
      ENV.slice(*ENVIRONMENT).merge(
        "PATH" => "#{ENV["PATH"]}:#{Dir.home}/.local/bin", # where Claude Code's installer puts it
        "CLAUDE_CODE_DISABLE_ATTACHMENTS" => "1" # or "@/some/file" in someone's notes would add that file to the prompt
      )
    end

    def explain(result)
      message = result["result"].to_s
      Rails.logger.error "Claude Code didn't answer (#{result["subtype"]}): #{message.truncate(500)}"

      if message.include?("/login")
        SIGNED_OUT
      elsif result["is_error"] && message.present?
        "Claude Code reported: #{message.truncate(200)}" # such as "You've hit your session limit · resets 3:45pm"
      else
        NO_TEXT
      end
    end
  end
end
