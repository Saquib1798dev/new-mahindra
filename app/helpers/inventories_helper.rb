# == Schema Information
#
# Table name: inventories
#
#  id                  :integer          not null, primary key
#  manufacturer_id     :integer
#  product_id          :integer
#  owner_id            :integer
#  facility_id         :integer
#  quantity            :decimal(12, 3)
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime
#  updated_at          :datetime
#  lock_version        :integer          default(0)
#  location            :string(255)
#  inventory_reference :string(255)      default(""), not null
#  fifo_no             :string(12)
#
# Indexes
#
#  unique_inventory_index  (product_id,owner_id,facility_id,location,inventory_reference) UNIQUE
#

module InventoriesHelper
end
