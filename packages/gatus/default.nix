{ lib
, buildGoModule
, fetchFromGitHub
}:
buildGoModule rec {
  pname = "gatus";
  version = "5.38.0";

  src = fetchFromGitHub {
    owner = "TwiN";
    repo = "gatus";
    rev = "v${version}";
    hash = "sha256-ols3YIqrrpZk+aNc5o5mCtvS2YDkqhMsIrL57YA7pLo=";
  };
  vendorHash = "sha256-/IfnwjAtBK0qlGQz7uqGzQ0nw7emW7jdptEMYoTMSoQ=";
  subPackages = [ "." ];

  meta = with lib; {
    description = "Automated developer-oriented status page";
    homepage = "https://github.com/TwiN/gatus";
    license = licenses.asl20;
    mainProgram = "gatus";
  };
}
