class AddServiceInLrs < ActiveRecord::Migration
  def self.up
    add_column :lrs, :service, :string, :limit => 20
  end

  def self.down
    remove_column :lrs, :service
  end
end
