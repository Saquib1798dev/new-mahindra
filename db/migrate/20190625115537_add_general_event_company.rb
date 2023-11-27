class AddGeneralEventCompany < ActiveRecord::Migration
  def up
  	EventMasterRecord.create(name: Event::GENERAL, entity_type: "Company", is_selectable_from_ui: false) unless EventMasterRecord.where(name: Event::GENERAL, entity_type: "Company").present?
  end

  def down
  end
end
