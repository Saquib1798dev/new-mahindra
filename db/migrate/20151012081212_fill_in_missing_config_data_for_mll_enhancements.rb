class FillInMissingConfigDataForMllEnhancements < ActiveRecord::Migration
  def up
    # Privileges
    [["book_turbo_consignment", "Can book turbo consignment"],
     ["edit_hold", "Can edit hold"],
     ["generate_package_labels", "Can generate package labels"],
     ["record_pickup_on_handheld", "Can Record Pick up on handheld"],
     ["record_delivery_on_handheld", "Can Record Delivery on handheld"],
     ["scan_delivery_on_handheld", "Can Scan Delivery on handheld"],
     ["record_secondary_on_handheld", "Can Record Secondary on handheld"],
     ["load_trailer_on_handheld", "Can Load trailer on handheld"],
     ["unload_trailer_on_handheld", "Can Unload Trailer on handheld"],
     ["load_trailer_by_package_scan_on_handheld", "Can Load Trailer by Package Scan"],
     ["unload_trailer_by_package_scan_on_handheld", "Can Unload Trailer by Package Scan"],
     ["record_turbo_consignment", "Can record turbo consignment"],
     ["record_internal_consignment", "Can record internal consignment"],
     ["manage_vehicles", "Manage Vehicles"],
     ["manage_attached_vehicles", "Manage Attached Vehicles"]].each { |code, description|
      if CompanyPrivilege.where(name: code).count.zero?
        CompanyPrivilege.create(name: code, description: description)
        puts "Inserted privilege: #{code}"
      end
    }

    # Category Codes
    [["Waiting for Permits", "Hold"],
     ["DACC", "Hold"],
     ["Discrepancy", "Hold"],
     ["Material Hold", "Hold"],
     ["GENERAL", "ShipxMessageTypeList"],
     ["DOCUMENT_PREPARATION", "ShipxMessageTypeList"],
     ["PACKING", "ShipxMessageTypeList"],
     ["OPERATION_EXCEPTIONS", "ShipxMessageTypeList"],
     ["FREIGHT_RATING_EXCEPTIONS", "ShipxMessageTypeList"],
     ["IMPORT_EXCEPTIONS", "ShipxMessageTypeList"],
     ["GENERAL", "UserAllowedShipxMessageTypeList"],
     ["DOCUMENT_PREPARATION", "UserAllowedShipxMessageTypeList"],
     ["PACKING", "UserAllowedShipxMessageTypeList"]].each { |name, category|
      if CategoryCode.where(name: name, category: category).count.zero?
        CategoryCode.create(name: name, category: category)
        puts "Inserted CategoryCode: #{name} / #{category}"
      end
    }

    # Event master record
    [["HOLD", "Lr"],
     ["RELEASED_FROM_HOLD", "Lr"],
     ["VEHICLE_CREATED", "Vehicle"],
     ["VEHICLE_UPDATED", "Vehicle"]].each { |name, entity_type|
      if EventMasterRecord.where(name: name, entity_type: entity_type).count.zero?
        EventMasterRecord.create(name: name, entity_type: entity_type, is_selectable_from_ui: false, notification_master_record_id: nil)
        puts "Adding EventMasterRecord name: #{name}"
      end
    }
  end

  def down
  end
end
