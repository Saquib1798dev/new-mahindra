class UpdateCategoryInNotification < ActiveRecord::Migration
  def up
  	nmr = NotificationMasterRecord.where(name: "Manifest.Closed").last
  	nmr.update_attributes!(category: "Request") if nmr.present?
  end

  def down
  end
end
