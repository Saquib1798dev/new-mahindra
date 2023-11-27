class AddWebsiteToShippers < ActiveRecord::Migration
  def self.up
    add_column :companies, :website, :string
    rename_column :companies, :how_did_you_hear_about_us, :tt_marketing_channel
  end

  def self.down
    remove_column :companies, :website
    rename_column :companies, :tt_marketing_channel, :how_did_you_hear_about_us
  end
end
