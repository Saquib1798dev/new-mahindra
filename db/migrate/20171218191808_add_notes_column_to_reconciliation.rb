class AddNotesColumnToReconciliation < ActiveRecord::Migration
  def up
  	add_column :reconciliations, :notes, :string
  	add_column :reconciliations, :reason, :string
  end

  def down
  	remove_column :reconciliations, :notes
  	remove_column :reconciliations, :reason
  end
end
