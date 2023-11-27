class RenameOriginAndDestinationAppendInput < ActiveRecord::Migration
  def self.up
    rename_column :quotes, :origin, :origin_input
    rename_column :quotes, :destination, :destination_input
  end

  def self.down
    rename_column :quotes, :origin_input, :origin
    rename_column :quotes, :destination_input, :destination
  end
end
