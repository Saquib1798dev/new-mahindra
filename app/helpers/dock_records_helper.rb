module DockRecordsHelper

	def get_dock_status(dock)
		if dock.dock_record.present?
		  status =	dock.dock_record.status == DockRecord::DOCK_IN ? "Occupied" : "Available"
		else
		  status = "Available"
		end
	end

	def get_vehicle_number_and_driver_details(dock)
		   dock_record = dock.dock_record
		if dock_record.present? && dock_record.status == DockRecord::DOCK_IN
		   vehicle = dock_record.vehicle
		   driver  = vehicle&.driver.presence || vehicle&.last_active_challan.try(:driver1)
		   "#{vehicle.try(:registration_number)}  
		   #{driver.try(:name)} / #{driver.try(:mobile_number)} " if driver.present?
	    end
	end

	def get_trip_details(dock)
		    dock_record = dock.dock_record
	     if dock_record.present? && dock_record.status == DockRecord::DOCK_IN
	        trip = dock_record.manifest
	        "(#{trip&.lane&.name}) Docked in since #{formatted_date(dock_record.updated_at, true)}.  (#{time_ago_in_words(dock_record.updated_at)} ago)."
	     end
	end

	def get_trip_link(dock)
		dock_record = dock.dock_record
	     if dock_record.present? && dock_record.status == DockRecord::DOCK_IN
	        trip = dock_record.manifest
	        link_to my_h(trip.try(:number)), trip
	     end
	end

	def driver_details(va)
		  driver = va.driver.presence || va.vehicle.last_active_challan.try(:driver1)
		 "#{driver.try(:name)} / #{driver.try(:mobile_number)}"
	end
end
