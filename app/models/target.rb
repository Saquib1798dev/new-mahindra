class Target < ActiveRecord::Base
  # stampable
  belongs_to                  :entity, :polymorphic => true
  validates_presence_of       :entity_id, :year
  validates_inclusion_of      :month, :in => (1..12).to_a, :message => '^Invalid month'
  validates_uniqueness_of     :month, :scope => [:entity_type, :entity_id, :year], :message => '^Target already exists'
  validate                    :tonnage_or_revenue_target_specified?

  def facility
    return entity if self.entity_type.downcase == 'facility'
  end

  def display_month
    TranstechHelper.display_month(self.year, self.month)
  end

  protected

  def tonnage_or_revenue_target_specified?
    errors.add(:base, "Either tonnage or revenue target should be specified") if self.tonnage.to_f == 0.0 && self.revenue.to_f == 0.0
  end

end

# == Schema Information
#
# Table name: targets
#
#  id          :integer          not null, primary key
#  entity_id   :integer          not null
#  entity_type :string(64)       not null
#  year        :integer          not null
#  month       :integer
#  tonnage     :decimal(12, 3)
#  revenue     :decimal(12, 3)
#  created_at  :datetime
#  updated_at  :datetime
#
