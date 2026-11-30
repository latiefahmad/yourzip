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
      url "https://github.com/latiefahmad/yourzip/releases/download/yourzip-v1.0.0/yourzip-aarch64-macos.tar.gz"
      sha256 "7dd168cca9cf5ab5b38e5d32cfdb5dba118a8a4b003f06c7cd76713e3f1ce87e"
    end
    on_intel do
      url "https://github.com/latiefahmad/yourzip/releases/download/yourzip-v1.0.0/yourzip-x86_64-macos.tar.gz"
      sha256 "6d0e9c0f80ffd0135a515c448a95bdab396d41047b6b15a87f61338332a02257"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/latiefahmad/yourzip/releases/download/yourzip-v1.0.0/yourzip-aarch64-linux.tar.gz"
      sha256 "56793edb0cb28592cca9ee466a033be8d85f2c0c291702a7024b5af863d6e9a7"
    end
    on_intel do
      url "https://github.com/latiefahmad/yourzip/releases/download/yourzip-v1.0.0/yourzip-x86_64-linux.tar.gz"
      sha256 "4658752b4105c6bace8da21d74447cf3002ba3e4a56b6d9cbdac0ba18a8310e8"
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
