# For homebrew-core, which takes only formulae built from source, and only
# once the repository and the homepage are 30 days old. Only the command line
# tool: the desktop app stays a cask in latiefahmad/tap. Before submitting,
# run `brew audit --strict --online`, `brew style`, a source build and
# `brew test`, and record the Homebrew version they ran under here.
class Yourzip < Formula
  desc "Extract huge archives in place, needing free space only for the contents"
  homepage "https://yourzip.dev"
  url "https://github.com/latiefahmad/yourzip/archive/refs/tags/yourzip-v.1.0.0.tar.gz"
  sha256 "96b4d022bef02cf026cc8d7b43ab959eec80a54bd90fd6cc3d1ae7bb067462b3"
  license any_of: ["MIT", "Apache-2.0"]
  head "https://github.com/latiefahmad/yourzip.git", branch: "main"

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args(path: "crates/cli")

    bin.install_symlink "yourzip" => "yz"
    generate_completions_from_executable(bin/"yourzip", "completions")
    (man1/"yourzip.1").write Utils.safe_popen_read(bin/"yourzip", "man")
    man1.install_symlink "yourzip.1" => "yz.1"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/yourzip --version")

    # A real extraction: the file comes out and the archive is gone.
    (testpath/"hello.txt").write "extracted\n"
    system "tar", "-cf", "test.tar", "hello.txt"
    rm "hello.txt"
    system bin/"yourzip", "extract", "--yes", "--keep-free", "0", "test.tar"
    assert_equal "extracted\n", (testpath/"test/hello.txt").read
    refute_path_exists testpath/"test.tar"
  end
end
