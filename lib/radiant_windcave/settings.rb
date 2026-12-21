module RadiantWindcave
  # Windcave's settings in Radiant, as the reader and membership manager
  # add theirs: defined when the site starts, defaults stored by a
  # migration. The REST username and API key are secrets, so they're in
  # the site's encrypted credentials, not here (Dean, 21 December 2026).
  module Settings
    TEST_MODE = "windcave.test_mode?"

    DEFINITIONS = {
      TEST_MODE => { type: :boolean, default: false,
                     notes: "Take payments on Windcave's test host, where no card is charged. Off: real payments" }
    }.freeze

    module_function

    # Adds the definitions, leaving any another extension made first.
    def register(definitions = ::Radiant::Config.definitions)
      DEFINITIONS.each do |key, options|
        next if definitions[key] && !definitions[key].empty?

        definitions[key] = ::Radiant::Config::Definition.new(options.merge(definer: "radiant_windcave"))
      end
    end

    # Stores each default the site doesn't have; gives the keys stored.
    def store_defaults(table = ConfigRow)
      have = table.where(key: DEFINITIONS.keys).pluck(:key)
      (DEFINITIONS.keys - have).each { |key| table.create!(key:, value: DEFINITIONS[key][:default].to_s) }
    end

    def test_mode? = ::Radiant::Config[TEST_MODE].to_s == "true"

    # The config table, without Radiant::Config's validation and cache.
    class ConfigRow < ::ActiveRecord::Base
      self.table_name = "config"
    end
  end
end
