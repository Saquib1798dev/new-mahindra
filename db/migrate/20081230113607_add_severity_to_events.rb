class AddSeverityToEvents < ActiveRecord::Migration
  def self.up
    add_column :events, :severity, :string, :limit => 10
  end

  def self.down
    remove_column :events, :severity
  end
end
