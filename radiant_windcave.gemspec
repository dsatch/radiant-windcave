require_relative "lib/radiant_windcave/version"

Gem::Specification.new do |spec|
  spec.name        = "radiant_windcave"
  spec.version     = RadiantWindcave::VERSION
  spec.authors     = [ "Dean Satchell" ]
  spec.homepage    = "https://github.com/dsatch/radiant-windcave"
  spec.summary     = "Windcave online payments for the Radiant membership manager and conference."
  spec.description = "Takes online payments through Windcave's hosted payment page, using its REST API. " \
                     "Replaces the PxPay 1.0 code in NZFFA's membership and conference extensions."
  spec.license     = "MIT"

  spec.required_ruby_version = ">= 3.3"

  spec.metadata["homepage_uri"]    = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["lib/radiant_windcave.rb", "lib/radiant_windcave/**/*", "db/**/*", "LICENSE", "README.md"]
  end

  spec.add_dependency "bigdecimal"
end
