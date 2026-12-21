require "radiant_windcave/version"
require "radiant_windcave/gateway"

module RadiantWindcave
  TEST_HOST = "uat.windcave.com"

  # Not set up: the site chose Windcave but its credentials have no
  # windcave username and API key. Members aren't offered online payment,
  # and the log says why.
  class NotSetUp
    def available? = false
    def start(**) = raise(Error, "Windcave isn't set up: the site's credentials need windcave.username and windcave.api_key")
    def result(_params) = start
  end

  # The gateway for the site, made when a payment needs it: the username
  # and API key from the encrypted credentials, the test or live host from
  # the windcave.test_mode? setting, and the currency from the membership
  # manager's membership.currency setting (NZD without it).
  def self.site_gateway(credentials: Rails.application.credentials.windcave, test_mode: Settings.test_mode?,
                        currency: ::Radiant::Config["membership.currency"])
    credentials = credentials.to_h.transform_keys(&:to_sym)
    unless credentials[:username].present? && credentials[:api_key].present?
      Rails.logger.warn("Windcave is the payment provider, but the credentials have no windcave username and api_key")
      return NotSetUp.new
    end

    Gateway.new(username: credentials[:username], api_key: credentials[:api_key],
                host: test_mode ? TEST_HOST : Gateway::LIVE_HOST, currency: currency.presence || "NZD")
  end
end

require "radiant_windcave/engine" if defined?(Rails::Engine)
