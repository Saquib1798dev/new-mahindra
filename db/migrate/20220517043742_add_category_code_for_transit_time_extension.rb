class AddCategoryCodeForTransitTimeExtension < ActiveRecord::Migration
  def up
    cc = CategoryCode.where(category: 'Extension Point', name: 'extended_transit_time', reference_1: 'Specific').first
    CategoryCode.create!(category: 'Extension Point', name: 'extended_transit_time', reference_1: 'Specific', reference_2: 'shipper, service_provider') unless cc.present?
  end

  def down
    cc = CategoryCode.where(category: 'Extension Point', name: 'extended_transit_time', reference_1: 'Specific').first
    cc.destroy if cc.present?
  end
end
