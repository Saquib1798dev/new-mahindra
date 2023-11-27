class AdditionOfColumnsRequiredForRateRevision < ActiveRecord::Migration
  def self.up
  	add_column :rating_rules, :start_date, :date
  	add_column :rating_rules, :end_date, :date
  	add_column :rating_rules, :revised, :boolean, :default => false

  	RatingRule.all.map{|r| r.start_date = r.contract.start_date; r.end_date = r.contract.end_date; r.save!}
  end

  def self.down
  	remove_column :rating_rules, :start_date
  	remove_column :rating_rules, :end_date
  	remove_column :rating_rules, :revised
  end
end
