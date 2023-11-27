class ChangePublishedColumnsForPayments < ActiveRecord::Migration
  def up
    rename_column :payments, :published, :payor_published                  if column_exists?(:payments, :published)
    add_column    :payments, :payee_published, :boolean, :default => false unless column_exists?(:payments, :payee_published)
  end

  def down
    rename_column :payments, :payor_published, :published                 if column_exists?(:payments, :payor_published)
    remove_column :payments, :payee_published                             if column_exists?(:payments, :payee_published)
  end
end
