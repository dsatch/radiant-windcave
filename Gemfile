source "https://rubygems.org"

gemspec

gem "minitest", "~> 5.25"
gem "rake"

# For the tests inside Radiant (test/rails): Radiant on Rails 8 from the
# fork's integration branch, and the membership manager Windcave offers
# itself to, with the reader and layouts gems it needs. None is on
# rubygems.org as a Rails 8 gem yet. A site needs neither to use the
# gateway alone. To use local checkouts instead:
# bundle config set --local local.radiant ../radiant
gem "radiant", github: "dsatch/radiant", branch: "integration"
gem "radiant_membership_manager", github: "dsatch/Radiant-membership-manager-extension", branch: "rails8"
gem "radiant_reader", github: "dsatch/radiant-reader-extension", branch: "rails8"
gem "radiant_layouts", github: "dsatch/radiant-share-layouts-extension", branch: "rails8"
gem "sqlite3", ">= 2.1"
