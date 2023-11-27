class SavedreportchangeSendToFromStringToText < ActiveRecord::Migration
  def up
  	change_column :saved_reports, :send_to, :string, :limit => 2048
  end

  def down
  	change_column :saved_reports, :send_to, :string, :limit => 255
  end
end
