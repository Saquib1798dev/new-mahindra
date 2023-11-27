class CreateSavedReports < ActiveRecord::Migration
  def self.up
    create_table :saved_reports do |t|
      t.string     :name,             :limit => 40
      t.string     :referer,          :limit => 80
      t.string     :base_report_name, :limit => 80
      t.text       :report_template
      t.integer    :creator_company_id
      t.boolean    :is_public
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :saved_reports
  end
end
