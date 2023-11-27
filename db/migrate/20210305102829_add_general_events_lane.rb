class AddGeneralEventsLane < ActiveRecord::Migration
  def up
  	 EventMasterRecord.create(name: Event::GENERAL, entity_type: "Lane", is_selectable_from_ui: false) unless EventMasterRecord.where(name: Event::GENERAL, entity_type: "Lane").present?
  end

  def down
  	EventMasterRecord.where(name: Event::GENERAL, entity_type: "Lane").map(&:destroy) if EventMasterRecord.where(name: Event::GENERAL, entity_type: "Lane").present?
  end
end
