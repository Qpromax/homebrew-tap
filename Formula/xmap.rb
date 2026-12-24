class Xmap < Formula
  desc "Fast port scanner"
  homepage "https://github.com/Qpromax/xmap"
  license "MIT"
  head "https://github.com/Qpromax/xmap.git", branch: "main"

  depends_on "rust" => :build

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_predicate bin/"xmap", :executable?
  end
end
