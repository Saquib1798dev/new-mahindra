class AddPaymentTid < ActiveRecord::Migration
  def up
    unless table_exists?(:payment_tids)
      create_table :payment_tids do |t|
        t.string      :name, limit: 50
        t.references  :company
        t.boolean     :is_active
        t.boolean     :is_default
        t.text        :config, limit: 65535
        t.string      :impl_class, limit: 50
        t.timestamps
        t.userstamps
      end
    end
    unless table_exists?(:payment_tid_facility_relationships)
      create_table :payment_tid_facility_relationships do |t|
        t.references :payment_tid
        t.references :facility
        t.timestamps
        t.userstamps
      end
    end
    add_index :payment_tids, [:company_id, :is_active], name: :idx_tids_company_id_active unless index_exists?( :payment_tids, [:company_id, :is_active], name: :idx_tids_company_id_active )
    add_index :payment_tid_facility_relationships, [:payment_tid_id, :facility_id], name: :idx_payement_tid_tid_facility unless index_exists?(:payment_tid_facility_relationships, [:payment_tid_id, :facility_id], name: :idx_payement_tid_tid_facility)
  end

  def self.down
    drop_table :payment_tid_facility_relationships if table_exists?(:payment_tid_facility_relationships)
    drop_table :payment_tids if table_exists?(:payment_tids)
  end

end
