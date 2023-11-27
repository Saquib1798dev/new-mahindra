class RemovePromotionsTable < ActiveRecord::Migration
  def self.up
    drop_table :service_provider_promotions
  end

  def self.down
  end
end
