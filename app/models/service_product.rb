class ServiceProduct < ActiveRecord::Base
  belongs_to	:product
  belongs_to  :grouping,  :polymorphic => true
  validates_presence_of   :product_id, message: '^Please select product from auto complete'
  validates_uniqueness_of :product_id, :scope => [:grouping_id, :grouping_type]

  def product_name
  	product.try(:name)
  end
end

# == Schema Information
#
# Table name: service_products
#
#  id            :integer          not null, primary key
#  product_id    :integer
#  grouping_type :string(255)
#  grouping_id   :integer
#  creator_id    :integer
#  updater_id    :integer
#  created_at    :datetime
#  updated_at    :datetime
#
