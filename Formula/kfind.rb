class Kfind < Formula
  desc "Fast Korean lemma and inflection search for code and documents"
  homepage "https://github.com/kfind-project/kfind"
  url "https://github.com/kfind-project/kfind/releases/download/v2.4.0/kfind-2.4.0.tar.gz"
  sha256 "f577354615e95d9ccc6779a49b79ef62492d9666f80610f7663733edaeb2dbc3"
  license :cannot_represent

  bottle do
    root_url "https://github.com/SeokminHong/homebrew-brew/releases/download/kfind-2.4.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:   "bd370e7c29841f268e58de44ba42c3f512c8c9e0a28e46f7e1bc5e3265ccf0be"
    sha256 cellar: :any_skip_relocation, arm64_sequoia: "8c1e3248ea872a466d9b978fba6b024e9114eb7a7d6b9c16142ee7dcb9c8245b"
    sha256 cellar: :any,                 x86_64_linux:  "20ae5cf74873a2e48c457d2ef4be17b95ae04fb85cf6de86a7af854843dd650e"
  end

  depends_on "rustup" => :build

  resource "full-pos-lexicon" do
    url "https://github.com/kfind-project/kfind/releases/download/v2.4.0/kfind-full-pos-2.4.0.tar.gz"
    sha256 "31bc8760c9d7408f99686afea2cdfa268af9bd2514152e16ebfc1d45e978c6c9"
  end

  resource "component-resource" do
    url "https://github.com/kfind-project/kfind/releases/download/v2.4.0/kfind-component-2.4.0.tar.gz"
    sha256 "309855bd0c4d02f3ff9a7a14460f9317bf100ae5a6f7ec6baca3c2b2875b5838"
  end

  resource "distribution-assets" do
    url "https://github.com/kfind-project/kfind/releases/download/v2.4.0/kfind-assets-2.4.0.tar.gz"
    sha256 "06bf2190e57c402a7e6eb12dac742882b63350bdbbc9a1a50d440703ec614822"
  end

  def install
    ENV.prepend_path "PATH", Formula["rustup"].bin
    system "rustup", "set", "profile", "minimal"
    system "rustup", "default", "1.97.0"
    system "cargo", "install", *std_cargo_args(path: "crates/kfind-cli")
    pkgshare.install "data/enriched/predicates.tsv" => "predicates.enriched.tsv"
    (share/"doc/kfind/LICENSES").install "data/enriched/NOTICE.md" => "NIKL-derived-data.md"

    resource("full-pos-lexicon").stage do
      pkgshare.install "lexicon.bin", "MANIFEST.toml"
      (share/"doc/kfind/LICENSES").install "LICENSES/mecab-ko-dic-COPYING"
    end

    resource("component-resource").stage do
      pkgshare.install "morphology-component-compact.kfc"
      pkgshare.install "MANIFEST.toml" => "component-MANIFEST.toml"
    end

    resource("distribution-assets").stage do
      man1.install "man/man1/kfind.1"
      bash_completion.install "completions/kfind.bash" => "kfind"
      zsh_completion.install "completions/_kfind"
      fish_completion.install "completions/kfind.fish"
      pkgshare.install "skills"
    end

    (share/"doc/kfind/LICENSES").install Dir["LICENSE*"]
  end

  post_install_steps do
    run "kfind", args: ["--check-data", "--data-dir", "{{pkgshare}}"], base: :bin
  end

  test do
    sample = testpath/"sample.txt"
    sample.write("아주 예쁜 길을 걸어 갔다.\n")

    assert_match "걸어", shell_output("#{bin}/kfind 걷다 #{sample}")
    agent = shell_output("#{bin}/kfind --broad --json v:걷다 #{sample}")
    assert_match '"text":"아주 예쁜 길을 걸어 갔다."', agent
    explain = shell_output("#{bin}/kfind 아주 #{sample} --explain query")
    assert_match "source: full-pos-lexicon", explain
    refute_match "full POS lexicon unavailable", explain

    irregular = testpath/"irregular.txt"
    irregular.write("선을 갈라 두었다.\n")
    assert_match "갈라", shell_output("#{bin}/kfind --broad v:가르다 #{irregular}")

    component = testpath/"component.txt"
    component.write("사용자권한을 확인했다.\n대학교를 방문했다.\n")
    assert_match "사용자권한", shell_output("#{bin}/kfind 권한 #{component}")
    assert_match "대학교를 방문했다.", shell_output("#{bin}/kfind 학교 #{component}")
    data_check = shell_output("#{bin}/kfind --check-data --json --data-dir #{pkgshare}")
    assert_match '"status":"ok"', data_check
    assert_match '"resource_version":"2.4.0"', data_check

    assert_predicate pkgshare/"skills/kfind/SKILL.md", :file?
    assert_predicate pkgshare/"predicates.enriched.tsv", :file?
    assert_predicate opt_share/"doc/kfind/LICENSES/NIKL-derived-data.md", :file?
    assert_match "name: kfind", shell_output("#{bin}/kfind --init --agent custom")
    system bin/"kfind", "--init", "--agent", "codex"
    installed_skill = testpath/".agents/skills/kfind/SKILL.md"
    assert_predicate installed_skill, :symlink?
    assert_equal (opt_pkgshare/"skills/kfind/SKILL.md").realpath, installed_skill.realpath
  end
end
