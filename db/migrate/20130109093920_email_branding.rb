class EmailBranding < ActiveRecord::Migration
  def self.up
    add_column :companies, :short_code, :string, :limit => 25
    add_column :companies, :host_url, :string, :limit => 127
  end

  def self.down
    remove_column :companies, :short_code
    remove_column :companies, :host_url
  end
end
