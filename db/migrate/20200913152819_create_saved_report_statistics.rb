
class CreateSavedReportStatistics < ActiveRecord::Migration
  def up
    create_table :saved_report_statistics do |t|
      t.references :saved_report
      t.string :periodicity
      t.datetime :start_time
      t.datetime :end_time
      t.string :time_taken
      t.string :status
      t.string :memory_usage

      t.timestamps
    end
    add_index :saved_report_statistics, :saved_report_id
  end

  def down
    drop_table :saved_report_statistics
  end
end
