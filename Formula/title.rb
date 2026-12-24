class Title < Formula
  desc "Update the terminal title bar with the output of real-time commands"
  homepage "https://github.com/Qpromax/title"
  license "MIT"
  head "https://github.com/Qpromax/title.git", branch: "main"

  def install
    system ENV.cxx, "-std=c++17", "-O2", "-Wall", "-Wextra", "-o", "title", "main.cpp"
    bin.install "title"
  end

  test do
    assert_predicate bin/"title", :executable?
  end
end
