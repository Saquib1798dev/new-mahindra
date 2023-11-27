class RenameCodPaymentColumn < ActiveRecord::Migration
  def change
  	if column_exists?(:cod_payments, :lr_id)
  		rename_column :cod_payments, :lr_id, :transport_order_id
  	end
  	if ActiveRecord::Base.connection.table_exists? 'cod_payments'
	  	lrs = SpecialServiceLine.where(special_service_id: 2).preload(requestable: :cod_payment).map(&:requestable).select{|lr| lr.delivered? && lr.cod_payment.blank? }
	  	lrs.each do |lr|
	  		toe = lr.transport_order_extension
	  		lr.create_cod_payment({amount: lr.cod_amount, is_payment_received: toe.is_cod_payment_received, payment_mode: toe.cod_payment_mode, ref1: toe.cod_payment_reference})
	  	end
	  end
  end
end
