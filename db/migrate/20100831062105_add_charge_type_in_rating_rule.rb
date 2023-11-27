class AddChargeTypeInRatingRule < ActiveRecord::Migration
  def self.up
    add_column :rating_rules, :charge_type, :string, :limit => 30
    RatingRule.update_all(:charge_type => TransportOrder::FREIGHT_CHARGE[:description])
    add_index :rating_rules, :charge_type
  end

  def self.down
    remove_index :rating_rules, :charge_type
    remove_column :rating_rules, :charge_type
  end
end
