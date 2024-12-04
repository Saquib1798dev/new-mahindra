class BarcodedItem < ActiveRecord::Base
  # stampable
  belongs_to :transport_order, :class_name => 'Lr'
  # we are currently doing this validation in Lr
  # validates_uniqueness_of :barcode, :scope => [:transport_order_id]
end

# == Schema Information
#
# Table name: barcoded_items
#
#  id                 :integer          not null, primary key
#  transport_order_id :integer
#  barcode            :string(50)
#  string             :string(50)
#  creator_id         :integer
#  updater_id         :integer
#  created_at         :datetime
#  updated_at         :datetime
#  received           :boolean
#
# Indexes
#
#  index_barcoded_items_on_transport_order_id  (transport_order_id)
#
