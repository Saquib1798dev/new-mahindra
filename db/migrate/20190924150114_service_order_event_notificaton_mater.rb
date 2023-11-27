class ServiceOrderEventNotificatonMater < ActiveRecord::Migration
  ARR = [
          {nmr_name: 'ServiceOrder.Created', sequence_number: 10, category: 'SupplementaryServiceOrder', emr_name: Event::CREATED, entity_type:'SupplementaryServiceOrder', is_selectable_from_ui: false},
          {nmr_name: 'ServiceOrder.Updated', sequence_number: 20, category: 'SupplementaryServiceOrder', emr_name: Event::UPDATED, entity_type:'SupplementaryServiceOrder', is_selectable_from_ui: false},
          {nmr_name: 'ServiceOrder.Canceled', sequence_number: 30, category: 'SupplementaryServiceOrder', emr_name: Event::CANCELED, entity_type:'SupplementaryServiceOrder', is_selectable_from_ui: false},
          {nmr_name: 'ServiceOrder.Started', sequence_number: 40, category: 'SupplementaryServiceOrder', emr_name: Event::STARTED, entity_type:'SupplementaryServiceOrder', is_selectable_from_ui: false},
          {nmr_name: 'ServiceOrder.Completed', sequence_number: 50, category: 'SupplementaryServiceOrder', emr_name: Event::COMPLETED, entity_type:'SupplementaryServiceOrder', is_selectable_from_ui: false},
          {sequence_number: 60, category: 'SupplementaryServiceOrder', emr_name: Event::EXECUTED, entity_type:'SupplementaryServiceOrder', is_selectable_from_ui: false},
          {sequence_number: 70, category: 'SupplementaryServiceOrder', emr_name: Event::GENERAL, entity_type:'SupplementaryServiceOrder', is_selectable_from_ui: true},
        ]
  def up
    ARR.each do |a| 
      nmr, emr = nil, nil
      obj = OpenStruct.new(a)
      if obj.nmr_name.present?
        nmr = NotificationMasterRecord.where(name: obj.nmr_name).first
        #Sequence number is not used but required. So, just passing.
        nmr = NotificationMasterRecord.create!(name: obj.nmr_name, sequence_number: obj.sequence_number, category: obj.category) unless nmr.present?
      end
      emr = EventMasterRecord.where(name: obj.emr_name, entity_type: obj.entity_type).first
      EventMasterRecord.create!(name: obj.emr_name, sequence_number: obj.sequence_number, entity_type: obj.entity_type, is_selectable_from_ui: obj.is_selectable_from_ui, notification_master_record_id: nmr&.id) unless emr.present?
    end
  end

  def down
    ARR.each do |a|
      obj = OpenStruct.new(a)
      EventMasterRecord.where(name: obj.emr_name, entity_type: obj.entity_type).map(&:destroy)
      NotificationMasterRecord.where(name: obj.nmr_name).map(&:destroy)
    end
  end
end
