require "rails/test_helper"

module RadiantWindcave
  # Installed, Windcave is offered to the membership manager; chosen in the
  # membership.payment_provider setting, payments go through it, made from
  # the site's credentials and settings.
  class EngineTest < ActiveSupport::TestCase
    Payments = RadiantMembershipManager::OnlinePayments

    # Radiant caches settings outside the database, so a test's rollback
    # doesn't undo them: each test starts from the database's settings.
    setup { Radiant::Config.initialize_cache }

    def with_credentials(windcave)
      credentials = Rails.application.credentials
      original = credentials.method(:windcave)
      credentials.define_singleton_method(:windcave) { windcave }
      yield
    ensure
      credentials.singleton_class.send(:remove_method, :windcave)
      credentials.define_singleton_method(:windcave, original) if original.owner == credentials.singleton_class
    end

    test "Windcave is offered as a payment provider, and is a Radiant extension" do
      assert_equal "Windcave", Payments.providers.fetch("windcave").name
      assert_includes Radiant::Config.definitions["membership.payment_provider"].selection, %w[Windcave windcave]
      assert_equal "Windcave payments", Engine.extension_name
    end

    test "chosen, payments go through Windcave, from the credentials and settings" do
      with_credentials({ username: "Growers_REST", api_key: "test-key" }) do
        refute Payments.available?, "not chosen yet"
        Radiant::Config["membership.payment_provider"] = "windcave"
        Radiant::Config["membership.currency"] = "AUD"
        gateway = Payments.gateway
        assert_instance_of Gateway, gateway
        assert_equal "sec.windcave.com", gateway.host
        assert_equal "AUD", gateway.currency

        Radiant::Config["windcave.test_mode?"] = "true"
        assert_equal "uat.windcave.com", Payments.gateway.host, "the setting counts at once"
      end
    end

    test "chosen but without credentials, no online payments" do
      with_credentials(nil) do
        Radiant::Config["membership.payment_provider"] = "windcave"
        refute Payments.available?
        assert_raises(Error) { Payments.start_order(7, amount: 10, return_url: "https://site/x") }
      end
    end

    test "test mode is a setting, off by default" do
      assert_equal "false", Settings::ConfigRow.find_by(key: "windcave.test_mode?").value
      definition = Radiant::Config.definitions["windcave.test_mode?"]
      assert definition.boolean?
      assert_match "test host", definition.notes
      assert_empty Settings.store_defaults, "stored once"
    end
  end
end
