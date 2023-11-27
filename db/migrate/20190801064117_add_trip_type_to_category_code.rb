class AddTripTypeToCategoryCode < ActiveRecord::Migration
  def up 
    category_codes = ['scheduled', 'adhoc']
    cct = CategoryCodeType.where(category: "TripType", managed_by_shipx_customer: true)
    cct = CategoryCodeType.create(category: "TripType", managed_by_shipx_customer: true) unless cct.present?

    ShipxCustomer.select(:company_id).map(&:company_id).each do |c_id|
      category_codes.each do |cc|
        CategoryCode.create(name: cc, category: cct.category, company_id: c_id)
      end
    end
  end

  def down
    CategoryCode.where(category: "TripType").map(&:destroy)
    CategoryCodeType.where(category: "TripType").map(&:destroy)
  end
end
