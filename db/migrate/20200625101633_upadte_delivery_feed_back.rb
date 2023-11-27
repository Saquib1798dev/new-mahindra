class UpadteDeliveryFeedBack < ActiveRecord::Migration
  def up
  	 dfe =  EventMasterRecord.where(name: "DELIVERY_FEEDBACK", entity_type: "Lr").first
  	 dfe .update_attributes( :is_selectable_from_ui => false ) if dfe .present?
  	 CompanyPrivilege.create(description: 'Can Enter Delivery Feedback' , name: 'can_enter_delivery_feedback', privilege_classification: 'Consignments') unless CompanyPrivilege.where(description: 'Can Enter Delivery Feedback' , name: 'can_enter_delivery_feedback', privilege_classification: 'Consignments').present?
  end

  def down
  	 dfe =  EventMasterRecord.where(name: "DELIVERY_FEEDBACK", entity_type: "Lr").first
  	 dfe .update_attributes( :is_selectable_from_ui => true ) if dfe .present?
  	 dfp = CompanyPrivilege.where(description: 'Can Enter Delivery Feedback' , name: 'can_enter_delivery_feedback', privilege_classification: 'Consignments').last
  	 dfp.destroy if dfp.present?
  end
end
