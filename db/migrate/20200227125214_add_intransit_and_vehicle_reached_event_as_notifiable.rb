class AddIntransitAndVehicleReachedEventAsNotifiable < ActiveRecord::Migration
  def up
  	unless NotificationMasterRecord.where(name: "Consignment.Intransit").present?
  	  intransit = NotificationMasterRecord.create(name: "Consignment.Intransit", category: "Request", sequence_number: 133)
      EventMasterRecord.where(name: Event::IN_TRANSIT, entity_type: "Lr").all.map{|emo| emo.update_attribute(:notification_master_record_id, intransit.id)} 
    end

    unless NotificationMasterRecord.where(name: "Manifest.Intransit").present?
  	  intransit = NotificationMasterRecord.create(name: "Manifest.Intransit", category: "Request", sequence_number: 134)
      EventMasterRecord.where(name: Event::IN_TRANSIT, entity_type: "Manifest").all.map{|emo| emo.update_attribute(:notification_master_record_id, intransit.id)} 
    end

    unless NotificationMasterRecord.where(name: "Challan.Intransit").present?
  	  intransit = NotificationMasterRecord.create(name: "Challan.Intransit", category: "Request", sequence_number: 135)
      EventMasterRecord.where(name: Event::IN_TRANSIT, entity_type: "Challan").all.map{|emo| emo.update_attribute(:notification_master_record_id, intransit.id)} 
    end

    unless NotificationMasterRecord.where(name: "Consignment.VehicleReached").present?
  	  vehicle_reached = NotificationMasterRecord.create(name: "Consignment.VehicleReached", category: "Request", sequence_number: 136)
      EventMasterRecord.where(name: Event::VEHICLE_REACHED, entity_type: "Lr").all.map{|emo| emo.update_attribute(:notification_master_record_id, vehicle_reached.id)} 
    end

    unless NotificationMasterRecord.where(name: "Challan.VehicleReached").present?
  	  vehicle_reached = NotificationMasterRecord.create(name: "Challan.VehicleReached", category: "Request", sequence_number: 137)
      EventMasterRecord.where(name: Event::VEHICLE_REACHED, entity_type: "Challan").all.map{|emo| emo.update_attribute(:notification_master_record_id, vehicle_reached.id)} 
    end

    unless NotificationMasterRecord.where(name: "Consignment.VehicleLeft").present?
  	  vehicle_left = NotificationMasterRecord.create(name: "Consignment.VehicleLeft", category: "Request", sequence_number: 138)
      EventMasterRecord.where(name: Event::VEHICLE_LEFT, entity_type: "Lr").all.map{|emo| emo.update_attribute(:notification_master_record_id, vehicle_left.id)} 
    end

    unless NotificationMasterRecord.where(name: "Manifest.VehicleLeft").present?
  	  vehicle_left = NotificationMasterRecord.create(name: "Manifest.VehicleLeft", category: "Request", sequence_number: 139)
      EventMasterRecord.where(name: Event::VEHICLE_LEFT, entity_type: "Manifest").all.map{|emo| emo.update_attribute(:notification_master_record_id, vehicle_left.id)} 
    end

    unless NotificationMasterRecord.where(name: "Challan.VehicleLeft").present?
  	  vehicle_left = NotificationMasterRecord.create(name: "Challan.VehicleLeft", category: "Request", sequence_number: 140)
      EventMasterRecord.where(name: Event::VEHICLE_LEFT, entity_type: "Challan").all.map{|emo| emo.update_attribute(:notification_master_record_id, vehicle_left.id)} 
    end

  end

  def down
  	lr_intransit = NotificationMasterRecord.where(name: "Consignment.Intransit")
  	if lr_intransit.present?
	  EventNotificationSubscription.where(notification_master_record_id: lr_intransit.map(&:id)).delete_all
	  lr_intransit.delete_all
	end

	manifest_intransit = NotificationMasterRecord.where(name: "Manifest.Intransit")
  	if manifest_intransit.present?
	  EventNotificationSubscription.where(notification_master_record_id: manifest_intransit.map(&:id)).delete_all
	  manifest_intransit.delete_all
	end

	challan_intransit = NotificationMasterRecord.where(name: "Challan.Intransit")
  	if challan_intransit.present?
	  EventNotificationSubscription.where(notification_master_record_id: challan_intransit.map(&:id)).delete_all
	  challan_intransit.delete_all
	end
  	
  	lr_vehicle_reached = NotificationMasterRecord.where(name: "Consignment.VehicleReached")
  	if lr_vehicle_reached.present?
	  EventNotificationSubscription.where(notification_master_record_id: lr_vehicle_reached.map(&:id)).delete_all 
	  lr_vehicle_reached.delete_all
	end

	challan_vehicle_reached = NotificationMasterRecord.where(name: "Challan.VehicleReached")
  	if challan_vehicle_reached.present?
	  EventNotificationSubscription.where(notification_master_record_id: challan_vehicle_reached.map(&:id)).delete_all 
	  challan_vehicle_reached.delete_all
	end

	lr_vehicle_left = NotificationMasterRecord.where(name: "Consignment.VehicleLeft")
  	if lr_vehicle_left.present?
	  EventNotificationSubscription.where(notification_master_record_id: lr_vehicle_left.map(&:id)).delete_all 
	  lr_vehicle_left.delete_all
	end

	challan_vehicle_left = NotificationMasterRecord.where(name: "Challan.VehicleLeft")
  	if challan_vehicle_left.present?
	  EventNotificationSubscription.where(notification_master_record_id: challan_vehicle_left.map(&:id)).delete_all 
	  challan_vehicle_left.delete_all
	end

	manifest_vehicle_left = NotificationMasterRecord.where(name: "Manifest.VehicleLeft")
  	if manifest_vehicle_left.present?
	  EventNotificationSubscription.where(notification_master_record_id: manifest_vehicle_left.map(&:id)).delete_all 
	  manifest_vehicle_left.delete_all
	end
  end
end
