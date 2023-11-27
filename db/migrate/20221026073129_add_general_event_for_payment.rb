class AddGeneralEventForPayment < ActiveRecord::Migration
  def up
    EventMasterRecord.create(name: Event::GENERAL, entity_type: "Payment", is_selectable_from_ui: false) unless EventMasterRecord.where(name: Event::GENERAL, entity_type: "Payment").present?
  end

  def down
    EventMasterRecord.where(name: Event::GENERAL, entity_type: "Payment").map(&:destroy) if EventMasterRecord.where(name: Event::GENERAL, entity_type: "Payment").present?
  end
end
