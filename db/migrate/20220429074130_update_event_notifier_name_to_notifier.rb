class UpdateEventNotifierNameToNotifier < ActiveRecord::Migration
  def up
    Extension.where(extension_point_type: "Notification").update_all(extension_point_type: "Notifier")
  end

  def down
  end
end
