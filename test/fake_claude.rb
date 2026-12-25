require "tmpdir"

# A stand-in for the claude program, so tests neither need it nor use up anyone's plan.
class FakeClaude
  def initialize(folder, output:, auth_method:, script:)
    @folder = folder
    File.write(path("output"), output)
    File.write(path("status"), { authMethod: auth_method, subscriptionType: ("max" if auth_method == "claude.ai") }.to_json)
    File.write(path("claude"), <<~SH, perm: 0o755)
      #!/bin/sh
      if [ "$1" = auth ]; then cat "#{path("status")}"; exit; fi
      printf '%s\\0' "$@" > "#{path("arguments")}"
      env > "#{path("environment")}"
      ls -A > "#{path("files")}"
      cat > "#{path("prompt")}"
      #{script}
      cat "#{path("output")}"
    SH
  end

  # How the program was called
  def asked? = File.exist?(path("arguments"))
  def prompt = read("prompt")
  def arguments = read("arguments").split("\0")
  def environment = read("environment").lines(chomp: true).to_h { |line| line.split("=", 2) }
  def files_in_reach = read("files").split

  def path(name) = File.join(@folder, name)

  private

  def read(name) = File.read(path(name))
end

module FakeClaudeHelper
  # answer: what Claude writes. output: everything the program prints, to test other results than an answer.
  def with_claude(answer: nil, output: claude_output(answer), auth_method: "claude.ai", script: nil)
    Dir.mktmpdir do |folder|
      claude = FakeClaude.new(folder, output: output, auth_method: auth_method, script: script)
      with_claude_plan { with_env("PATH" => "#{folder}:#{ENV["PATH"]}") { yield claude } }
    end
  end

  def with_claude_plan
    Rails.configuration.x.claude_plan = true
    yield
  ensure
    Rails.configuration.x.claude_plan = false
  end

  def with_env(values)
    before = ENV.to_h.slice(*values.keys)
    ENV.update(values)
    yield
  ensure
    values.each_key { |name| ENV[name] = before[name] }
  end

  def claude_output(answer)
    {
      subtype: "success", is_error: false, structured_output: answer,
      usage: { input_tokens: 2, cache_creation_input_tokens: 1000, cache_read_input_tokens: 200, output_tokens: 300 },
      modelUsage: { "claude-haiku-5-5" => { outputTokens: 5 }, "claude-opus-5-6" => { outputTokens: 295 } }
    }.to_json
  end

  def claude_error(message)
    { subtype: "success", is_error: true, result: message, usage: {}, modelUsage: {} }.to_json
  end

  def claude_post(text, headline: "A headline", hashtags: %w[Laptop WorkFromHome])
    { headline: headline, text: text, hashtags: hashtags }
  end
end
