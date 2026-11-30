# The command line tool from the prebuilt release tarballs, for the tap
# latiefahmad/homebrew-tap. The desktop app is the cask in ../Casks.
class Yourzip < Formula
  desc "Extract huge archives in place, needing free space only for the contents"
  homepage "https://yourzip.dev"
  license any_of: ["MIT", "Apache-2.0"]

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/latiefahmad/yourzip/releases/download/yourzip-v.1.0.0/yourzip-aarch64-macos.tar.gz"
      sha256 "f855d25be52850e3a7ab72a68cf4252f7702b4b79ea5d1b67f4a7fea7d81e927"
    end
    on_intel do
      url "https://github.com/latiefahmad/yourzip/releases/download/yourzip-v.1.0.0/yourzip-x86_64-macos.tar.gz"
      sha256 "a9bc222bb166c62dea910914d4552e71214e0f63b273f6c13b61867bdfae8433"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/latiefahmad/yourzip/releases/download/yourzip-v.1.0.0/yourzip-aarch64-linux.tar.gz"
      sha256 "aaea8e37f475dfa51569a38c759ef934a29b7511939618d370963b8304748a5e"
    end
    on_intel do
      url "https://github.com/latiefahmad/yourzip/releases/download/yourzip-v.1.0.0/yourzip-x86_64-linux.tar.gz"
      sha256 "4bbba16848cebe8197477bf78527eaf8dfdc8cc20dafa09b217c4e161a4cb140"
    end
  end

  def install
    bin.install "yourzip"
    bin.install_symlink "yourzip" => "yz"
    man1.install "man/yourzip.1"
    man1.install_symlink "yourzip.1" => "yz.1"
    bash_completion.install "completions/yourzip.bash" => "yourzip"
    zsh_completion.install "completions/_yourzip"
    fish_completion.install "completions/yourzip.fish"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/yourzip --version")

    # A real extraction: the file comes out and the archive is gone.
    (testpath/"hello.txt").write "extracted\n"
    system "tar", "-cf", "test.tar", "hello.txt"
    rm "hello.txt"
    system bin/"yz", "extract", "--yes", "--keep-free", "0", "test.tar"
    assert_equal "extracted\n", (testpath/"test/hello.txt").read
    refute_path_exists testpath/"test.tar"
  end
end
