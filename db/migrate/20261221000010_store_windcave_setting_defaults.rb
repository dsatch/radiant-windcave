# Windcave's setting defaults, stored once where a site doesn't have them.
class StoreWindcaveSettingDefaults < ActiveRecord::Migration[8.0]
  def up
    stored = RadiantWindcave::Settings.store_defaults
    say "stored Windcave setting defaults: #{stored.join(', ')}" if stored.any?
    FileUtils.touch(Radiant::Config.cache_file) if stored.any? && File.exist?(Radiant::Config.cache_file)
  end

  # The settings stay: a site may have changed them since.
  def down; end
end
