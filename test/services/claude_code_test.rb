require "test_helper"

class ClaudeCodeTest < ActiveSupport::TestCase
  test "returns the answer, the model that wrote it and the tokens it took" do
    with_claude(answer: { word: "hello" }) do |claude|
      answer = ask("Say hello")

      assert_equal({ "word" => "hello" }, answer.data)
      assert_equal [ "claude-opus-5-6", 1202, 300 ], [ answer.model, answer.input_tokens, answer.output_tokens ]
      assert_equal "Say hello", claude.prompt
      { "--model" => "sonnet", "--system-prompt" => "Be brief", "--json-schema" => '{"type":"object"}' }.each do |option, value|
        assert_equal value, claude.arguments[claude.arguments.index(option) + 1]
      end
    end
  end

  test "keeps API keys and other secrets of this app away from the program" do
    secrets = { "ANTHROPIC_API_KEY" => "key", "ANTHROPIC_AUTH_TOKEN" => "token", "CLAUDE_CODE_USE_BEDROCK" => "1", "RAILS_MASTER_KEY" => "master" }

    with_env(secrets) do
      with_claude(answer: {}) do |claude|
        ask
        assert_empty claude.environment.keys & secrets.keys
        assert_equal ENV["HOME"], claude.environment["HOME"], "the sign-in is stored there"
      end
    end
  end

  test "gives Claude no tools, no files and none of this computer's Claude Code setup" do
    with_claude(answer: {}) do |claude|
      ask "Quote @/etc/hostname"

      assert_equal "", claude.arguments[claude.arguments.index("--tools") + 1]
      assert_includes claude.arguments, "--safe-mode"
      assert_empty claude.files_in_reach
      assert_equal "1", claude.environment["CLAUDE_CODE_DISABLE_ATTACHMENTS"], "or the file would become part of the prompt"
    end
  end

  test "asks nothing unless a Claude plan is signed in" do
    %w[none api_key].each do |auth_method|
      with_claude(answer: {}, auth_method: auth_method) do |claude|
        assert_equal ClaudeCode::SIGNED_OUT, problem { ask }
        assert_not claude.asked?
      end
    end
  end

  test "never runs where other people use the app" do
    with_claude(answer: {}) do |claude|
      Rails.configuration.x.claude_plan = false

      assert_equal ClaudeCode::LOCAL_ONLY, problem { ask }
      assert_not claude.asked?
    end
  end

  test "names the plan that is signed in" do
    with_claude { assert_equal "Max", ClaudeCode.plan }
  end

  test "passes on what Claude Code says about a used-up plan" do
    with_claude(output: claude_error("You've hit your session limit · resets 3:45pm")) do
      assert_equal "Claude Code reported: You've hit your session limit · resets 3:45pm", problem { ask }
    end
  end

  test "explains a sign-in that has run out" do
    with_claude(output: claude_error("Login expired · Please run /login")) { assert_equal ClaudeCode::SIGNED_OUT, problem { ask } }
  end

  test "explains an answer without a usable text" do
    with_claude(answer: nil) { assert_equal ClaudeCode::NO_TEXT, problem { ask } }
    with_claude(output: { subtype: "error_max_structured_output_retries", is_error: true, errors: [] }.to_json) { assert_equal ClaudeCode::NO_TEXT, problem { ask } }
  end

  test "explains a program that stops without an answer" do
    with_claude(output: "") { assert_equal ClaudeCode::NO_ANSWER, problem { ask } }
    with_claude(output: "Segmentation fault") { assert_equal ClaudeCode::NO_ANSWER, problem { ask } }
  end

  test "stops the program when it takes too long" do
    stub_const(ClaudeCode, :TIME_LIMIT, 1) do
      with_claude(answer: {}, script: "echo $$ > \"$(dirname \"$0\")/pid\"; sleep 30") do |claude|
        assert_equal ClaudeCode::TOO_SLOW, problem { ask }
        assert_raises(Errno::ESRCH) { Process.kill(0, File.read(claude.path("pid")).to_i) }
      end
    end
  end

  test "explains a missing program, and finds it where its installer puts it" do
    Dir.mktmpdir do |home|
      with_claude_plan do
        with_env("PATH" => "/usr/bin:/bin", "HOME" => home) do
          assert_equal ClaudeCode::NOT_INSTALLED, problem { ask }

          FileUtils.mkdir_p "#{home}/.local/bin"
          File.write "#{home}/.local/bin/claude", "#!/bin/sh\necho '{\"authMethod\":\"claude.ai\",\"subscriptionType\":\"pro\"}'", perm: 0o755
          assert_equal "Pro", ClaudeCode.plan
        end
      end
    end
  end

  private

  def ask(prompt = "Say hello")
    ClaudeCode.ask(prompt, instructions: "Be brief", schema: { type: "object" }, model: "sonnet")
  end

  def problem(&)
    assert_raises(ClaudeCode::Error, &).message
  end
end
