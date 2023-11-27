class AddLrToInvoiceImport < BaseImport
  FIELDS = { 'number'              => {:mandatory=>true,:title=>'number',:primary=>true}
             

           }
  CONFIG = { model: Invoice, 
              type: :master, 
          custom_update_action: :find_invoice_and_add_to_lr
        }

        def find_invoice_and_add_to_lr(primary_hash, data_object, live_run)
            attrs    = data_object[:header].except(:missing_value_fields).with_indifferent_access
            number   = attrs["number"]
            @invoice = Invoice.find_by_id (@file_uploader.try(:reference_id))
            @invoice.try(:find_eligible_challans_and_add_to_invoice,number)
        end

end
