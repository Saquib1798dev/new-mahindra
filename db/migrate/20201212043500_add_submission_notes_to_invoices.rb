class AddSubmissionNotesToInvoices < ActiveRecord::Migration
  def change
    add_column :invoices, :submission_notes, :text unless column_exists?(:invoices, :submission_notes)
  end
end
