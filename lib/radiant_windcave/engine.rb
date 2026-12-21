require "radiant/extension"
require "radiant_windcave/settings"

module RadiantWindcave
  # Windcave as a Radiant extension. Installing it offers Windcave as a
  # payment provider; the membership.payment_provider setting chooses it
  # (Dean, 21 December 2026). It needs no membership manager to load: it
  # registers with the membership manager's OnlinePayments only when that
  # is installed too.
  class Engine < Rails::Engine
    include Radiant::Extension

    extension_name "Windcave payments"
    description    "Online payments through Windcave's hosted payment page."
    version        RadiantWindcave::VERSION
    url            "https://github.com/dsatch/radiant-windcave"

    initializer "radiant_windcave.provider" do
      if defined?(RadiantMembershipManager::OnlinePayments)
        RadiantMembershipManager::OnlinePayments.register(:windcave, name: "Windcave") { RadiantWindcave.site_gateway }
      end
    end

    config.to_prepare { RadiantWindcave::Settings.register }
  end
end
