class AddAdditionlaEmailsToSavedReports < ActiveRecord::Migration
  def up
    add_column :saved_reports, :additional_emails, :string, :limit => 2048, default: "--- []\n" unless column_exists?(:saved_reports, :additional_emails)
  end

  def self.down
    remove_column :saved_reports, :additional_emails 
  end
end
