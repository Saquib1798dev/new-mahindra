class ZeroValueRating < ActiveRecord::Migration
  def up
    RatingRule.where(unit: RatingRule::PERCENTAGE).where(charge_type: TransportOrder::FREIGHT_CHARGE[:description]).map{ |rr| rr.rating_rule_logic = ''; rr.save! }
  end

  def down
  end
end
