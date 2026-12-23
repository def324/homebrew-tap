class Megawren < Formula
  desc "Terminal file browser and transfer client for MEGA"
  homepage "https://github.com/def324/megawren"
  url "https://github.com/def324/megawren/archive/refs/tags/v0.5.2.tar.gz"
  sha256 "ad011a34abd2a76c15b147bd6c3e6589e015ef1816b2ff21fb70b3f8eaa1b40c"
  license "MIT"

  bottle do
    root_url "https://github.com/def324/homebrew-tap/releases/download/megawren-0.5.2"
    sha256 cellar: :any, arm64_tahoe:   "5c52fe18dcb48fae55008facb6d43e81706bc2ec596664f13049307643e3d4d8"
    sha256 cellar: :any, arm64_sequoia: "6f49a32dfcbbd610f93b054da027365b0e2f633c1329d2b8f02e89d762e77c2f"
    sha256 cellar: :any, arm64_linux:   "5f30499edab69edbee9e4d7d8dc20e7f783e9160ab1e8f941c7fd8a1713e5de5"
    sha256 cellar: :any, x86_64_linux:  "11723ba0cda005049fbb9e175483eb5cbcacd73ee9a6094ec0e203209e483fa4"
  end

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  depends_on "cryptopp"
  depends_on "icu4c@79"
  depends_on "libsodium"
  depends_on "zstd"

  uses_from_macos "python" => :build
  uses_from_macos "rsync" => :build
  uses_from_macos "curl"
  uses_from_macos "sqlite"

  on_macos do
    depends_on macos: :sequoia
  end

  on_linux do
    depends_on "openssl@3"
  end

  # The official SDK is a pinned upstream submodule without a standalone core formula.
  resource "mega-sdk" do
    url "https://github.com/meganz/sdk/archive/8576e539c973fb718951ce7e0f36025b3f39833b.tar.gz"
    version "10.23.0"
    sha256 "4930f96af6a5427512d2f95fbd306bc623e57745a515df3802d651d7b0829ee8"
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    sdk = buildpath/"vendor/mega"
    resource("mega-sdk").stage sdk
    ENV["MEGAWREN_SDK_SOURCE"] = sdk
    ENV["CRYPTOPP_PREFIX"] = formula_opt_prefix("cryptopp")
    ENV.prepend_path "CMAKE_PREFIX_PATH", formula_opt_prefix("icu4c@79")
    ENV["BUILD_JOBS"] = ENV.make_jobs.to_s
    ENV["ZSTD_SYS_USE_PKG_CONFIG"] = "1"
    system "./scripts/build-sdk.sh", "-DCMAKE_INSTALL_PREFIX=#{libexec}", "-DCMAKE_INSTALL_LIBDIR=lib",
                                    "-DCMAKE_INSTALL_INCLUDEDIR=#{buildpath}/target/sdk/include"
    (libexec/"lib").install Dir["target/sdk/lib/libSDKlib*"]
    system "./scripts/cargo.sh", "build", "--release", "--locked", "--offline"
    bin.install "target/release/megawren"
    pkgshare.install "THIRD_PARTY_NOTICES.md"
    system "python3", "scripts/package.py", "--licenses-only", pkgshare/"licenses"
  end

  test do
    output = shell_output("#{bin}/megawren status")
    assert_match "#{testpath}/.megawren/session.enc (none)", output
    refute_path_exists testpath/".megawren"
    assert_match "No saved login", shell_output("#{bin}/megawren --unlock-stdin ls --json </dev/null 2>&1", 1)
  end
end
