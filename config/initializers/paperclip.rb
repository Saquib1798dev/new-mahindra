Paperclip.options[:content_type_mappings] = { jpg:  ["image/png", "image/jpeg"],
                                              jpeg: ["image/png", "image/jpeg"],
                                              jpe:  ["image/png", "image/jpeg"],
                                              png:  ["image/png", "image/jpeg"],
                                              csv:  ["text/plain", "application/vnd.ms-excel"] }
Paperclip.interpolates :shipx_customer_id do |attachment, style|
    attachment.instance.shipx_customer_id.presence || 0
end
