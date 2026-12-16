class Kfind < Formula
  desc "Fast Korean lemma and inflection search for code and documents"
  homepage "https://github.com/kfind-project/kfind"
  url "https://github.com/kfind-project/kfind/releases/download/v2.3.0/kfind-2.3.0.tar.gz"
  sha256 "3764ddc15edb7bf7e66dfe9d8987d326f2a115d07e89101e18210c1150ee2891"
  license :cannot_represent

  bottle do
    root_url "https://github.com/SeokminHong/homebrew-brew/releases/download/kfind-2.3.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:   "03556b1a25cd0f107370749ce1369a9a692b91ba32e4d18900fe64a12ebcb987"
    sha256 cellar: :any_skip_relocation, arm64_sequoia: "d7ace47e20f9857b992281791823cc14ef5505933980e154547268205b6fe3c3"
    sha256 cellar: :any,                 x86_64_linux:  "3284ac1b5937a8e5d1cc894756ad870d6ee4f144fc351956ea493753c3e1a994"
  end

  depends_on "rustup" => :build

  resource "full-pos-lexicon" do
    url "https://github.com/kfind-project/kfind/releases/download/v2.3.0/kfind-full-pos-2.3.0.tar.gz"
    sha256 "31bc8760c9d7408f99686afea2cdfa268af9bd2514152e16ebfc1d45e978c6c9"
  end

  resource "component-resource" do
    url "https://github.com/kfind-project/kfind/releases/download/v2.3.0/kfind-component-2.3.0.tar.gz"
    sha256 "be5d6ac1295718404533a1267cbecb45e4e3b33c51c5265fdf731304fb1eac13"
  end

  resource "distribution-assets" do
    url "https://github.com/kfind-project/kfind/releases/download/v2.3.0/kfind-assets-2.3.0.tar.gz"
    sha256 "22568b3c8f5333e3ff103b71902cea8da14597fcbd02a2cc600b06deda956d0d"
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
    assert_match '"resource_version":"2.3.0"', data_check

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
