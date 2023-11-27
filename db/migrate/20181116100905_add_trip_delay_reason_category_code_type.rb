class AddTripDelayReasonCategoryCodeType < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.where(category: "TripDelayReason", reference_1_desc: "Responsibility")
    if !cct.present?
      cct = CategoryCodeType.create(category: "TripDelayReason", reference_1_desc: "Responsibility", managed_by_shipx_customer: true)
      CategoryCode.create(name: "Checkpost Hold", category: cct.category, reference_1: "Govt Issue")
      CategoryCode.create(name: "Flood / Rain", category: cct.category, reference_1: "Act of God")
      CategoryCode.create(name: "Bandh / Strike", category: cct.category, reference_1: "Act of God")
      CategoryCode.create(name: "Vehicle Accident", category: cct.category, reference_1: "Driver")
    end
  end

  def down
    CategoryCode.where(name: "Checkpost Hold", category: "TripDelayReason", reference_1: "Govt Issue").map(&:destroy)
    CategoryCode.where(name: "Flood / Rain", category: "TripDelayReason", reference_1: "Act of God").map(&:destroy)
    CategoryCode.where(name: "Bandh / Strike", category: "TripDelayReason", reference_1: "Act of God").map(&:destroy)
    CategoryCode.where(name: "Vehicle Accident", category: "TripDelayReason", reference_1: "Driver").map(&:destroy)
    CategoryCodeType.where(category: "TripDelayReason", reference_1_desc: "Responsibility").map(&:destroy) 
  end
end
