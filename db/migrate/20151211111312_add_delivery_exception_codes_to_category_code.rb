class AddDeliveryExceptionCodesToCategoryCode < ActiveRecord::Migration
  def change
    CategoryCode.create!(name: "InvalidAddress", category: 'DeliveryExceptionCode') unless CategoryCode.where(name: "InvalidAddress", category: 'DeliveryExceptionCode').exists?
  end
end
