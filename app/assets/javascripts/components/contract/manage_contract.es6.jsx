class ManageContracts extends React.Component {

  constructor(props) {
    super(props);
    this.state = {};
    this.state.value = "";
    this.state.error = null;
    this.state.type = this.props.type;
    this.state.request = {url: window.location.href, method:"GET", body: null, id: "manage_contracts"};
    this.state.status = this.props.status;
    this.state.company_list = [];
    this.state.customer_list=[];
    this.state.customer_id = null;
    this.state.company_id = this.props.company_id;
    this.state.provided_service_option_id = null;
    this.state.contracts = [];
    this.state.contract_list = [];
    this.state.status_list = [{label: "Active", value: "active"}, {label: "Expired", value: "expired"}, {label: "Suspended", value: "suspended"}, {label: "Closed", value: "closed"}];
    this.state.types = [{label: "Customer", value: "customer"},{label: "Vendor", value: "vendor"},{label: "General", value: "general"}];
    this.state.handleGroupSelectC = this.handleGroupSelectC.bind(this);
    this.state.columnsList = [];
    this.state.services = [];
    this.state.names=[];
    this.state.name=null;
    this.state.invoice_codes = [];
    this.state.internal_orders =[];
    this.state.in_order_number=null;
    this.state.freigh_from=null
    this.state.freigh_froms=[]
    this.state.invoice_fac = null
    this.state.list_count = this.props.list_count;
    this.state.default_select=[{label: "Select All " , value: null}]
  }
  componentWillMount(){
    this.fetchTh()
    request = this.state.request;
    params = {company_id: this.state.company_id, invoice_group: this.state.invoice_group, status: this.state.status, name: this.state.name,
              type: this.state.type, provided_service_option_id: this.state.provided_service_option_id, customer_id: this.state.customer_id, limit: this.state.list_count };
    params = HashtoParams(params)
    request.url = window.location.href.replace(/manage_contracts.*/,"fetch_contracts?").concat(params)
    fetchData = new FetchData(request);
    this.setState({loading: true, isFetching:true});
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
        if([null, undefined, 'null', 'nil'].includes(this.state.provided_service_option_id) && [null, undefined, 'null', 'nil'].includes(this.state.name) && [null, undefined, 'null', 'nil'].includes(this.state.company_id) && [null, undefined, 'null', 'nil'].includes(this.state.customer_id)){
          this.fetchServices(response.body.contracts)     
          this.fetchNames(response.body.contracts)
          this.fetchCompany(response.body.contracts)
          if(this.state.type == 'vendor' || this.state.type == 'customer'){
            this.fetchInvoiceCodes(response.body.contracts)
            this.fetchInternalOrders(response.body.contracts)
            this.fetchFreighs(response.body.contracts)
          }
          if(this.state.type == 'vendor'){ this.fetCustomers(response.body.contracts) }
          this.setState({contracts: response.body.contracts})
        }
        this.setState({isFetching: false, contract_list: response.body.contracts, loading: false})
        //this.handleClick(50, true);
       } 
       else {
        javascript:location.href = window.location.href;
       }
     })
     .catch(error => {
       console.log(error);
     });
  }

  fetchTh(){
    var columnsList=[]
    if(this.state.type == 'customer'){
      columnsList=[{key:'name', input_field: false, input_type: null, sortable: true, column_ref: "name", column_name: "Name" ,className: null, sorting_type: "string"},
                  {key:'company_name', input_field: false, input_type: null, sortable: true, column_ref: "company_name", column_name: "Company Name" ,className: null, sorting_type: "string"},
                  {key:'start_date', input_field: false, input_type: null, sortable: true, column_ref: "start_date", column_name: "Start Date" ,className: null, sorting_type: "date"},
                  {key:'end_date', input_field: false, input_type: null, sortable: true, column_ref: "end_date", column_name: "End Date" ,className: null, sorting_type: "date"},
                  {key:'internal_order_number', input_field: false, input_type: null, sortable: true, column_ref: "Internal Order", column_name: "Internal Order" ,className: 'internal_order_number', sorting_type: "string"},
                  {key:'invoice_to', input_field: false, input_type: null, sortable: true, column_ref: "Invoice To", column_name: "Invoice To" ,className: null, sorting_type: "string"},
                  {key:'service', input_field: false, input_type: null, sortable: true, column_ref: "Service", column_name: "Service" ,className: null, sorting_type: "string"},
                  {key:'payment_mode', input_field: false, input_type: null, sortable: true, column_ref: "payment_mode", column_name: "Payment Mode" ,className: null, sorting_type: "string"},
                  {key:'priority', input_field: false, input_type: null, sortable: true, column_ref: "priority", column_name: "Priority" ,className: null, sorting_type: "string"},
                  {key:'freight_from', input_field: false, input_type: null, sortable: true, column_ref: "freight_from", column_name: "Freight From" ,className: null, sorting_type: "string"},
                  ]
    }else if(this.state.type == 'vendor'){
      columnsList=[{key:'name', input_field: false, input_type: null, sortable: true, column_ref: "name", column_name: "Name" ,className: null, sorting_type: "string"},
                  {key:'company_name', input_field: false, input_type: null, sortable: true, column_ref: "company_name", column_name: "Company Name" ,className: null, sorting_type: "string"},
                  {key:'start_date', input_field: false, input_type: null, sortable: true, column_ref: "start_date", column_name: "Start Date" ,className: null, sorting_type: "date"},
                  {key:'end_date', input_field: false, input_type: null, sortable: true, column_ref: "end_date", column_name: "End Date" ,className: null, sorting_type: "date"},
                  {key:'internal_order_number', input_field: false, input_type: null, sortable: true, column_ref: "Internal Order", column_name: "Internal Order" ,className: 'internal_order_number', sorting_type: "string"},
                  {key:'invoice_from', input_field: false, input_type: null, sortable: true, column_ref: "Invoice From", column_name: "Invoice From" ,className: null, sorting_type: "string"},
                  {key:'customer_name', input_field: false, input_type: null, sortable: true, column_ref: "Customer Name", column_name: "Customer Name" ,className: 'customer_name', sorting_type: "string"},
                  {key:'service', input_field: false, input_type: null, sortable: true, column_ref: "Service", column_name: "Service" ,className: null, sorting_type: "string"},
                  {key:'payment_mode', input_field: false, input_type: null, sortable: true, column_ref: "payment_mode", column_name: "Payment Mode" ,className: null, sorting_type: "string"},
                  {key:'priority', input_field: false, input_type: null, sortable: true, column_ref: "priority", column_name: "Priority" ,className: null, sorting_type: "string"},
                  {key:'freight_from', input_field: false, input_type: null, sortable: true, column_ref: "freight_from", column_name: "Freight From" ,className: null, sorting_type: "string"},
                  ]
    }else{
      columnsList=[{key:'name', input_field: false, input_type: null, sortable: true, column_ref: "name", column_name: "Name" ,className: null, sorting_type: "string"},
                  {key:'company_name', input_field: false, input_type: null, sortable: true, column_ref: "company_name", column_name: "Company Name" ,className: null, sorting_type: "string"},
                  {key:'start_date', input_field: false, input_type: null, sortable: true, column_ref: "start_date", column_name: "Start Date" ,className: null, sorting_type: "date"},
                  {key:'end_date', input_field: false, input_type: null, sortable: true, column_ref: "end_date", column_name: "End Date" ,className: null, sorting_type: "date"},
                  {key:'internal_order_number', input_field: false, input_type: null, sortable: true, column_ref: "Internal Order", column_name: "Internal Order" ,className: 'internal_order_number', sorting_type: "string"},
                  {key:'service', input_field: false, input_type: null, sortable: true, column_ref: "Service", column_name: "Service" ,className: null, sorting_type: "string"},
                  {key:'payment_mode', input_field: false, input_type: null, sortable: true, column_ref: "payment_mode", column_name: "Payment Mode" ,className: null, sorting_type: "string"},
                  {key:'priority', input_field: false, input_type: null, sortable: true, column_ref: "priority", column_name: "Priority" ,className: null, sorting_type: "string"},
                  {key:'freight_from', input_field: false, input_type: null, sortable: true, column_ref: "freight_from", column_name: "Freight From" ,className: null, sorting_type: "string"},
                  ]
    }
    this.setState({columnsList: columnsList})
  }

  fetchInvoiceCodes(contracts){
    fac = this.state.type == "customer" ? 'invoice_to' : 'invoice_from'
    contract_services = contracts.filter(function(contract){
      if( contract[fac] != null){
        return contract;
      }
    }).map(function(contract){
      return {label: contract[fac], value: contract[fac]}
    })
    contract_services.unshift({label: "Select All ", value: null})
    a =[];
    contract_services.forEach(function(loc){ 
      x = false
      a.find(function(l){ if(l.label == loc.label){ x = true;}})
      if (!x){
        a.push(loc)
      }
    })
    this.setState({invoice_codes: a});
  }

  fetchInternalOrders(contracts){
    contract_services = contracts.filter(function(contract){
      if( contract.internal_order_number != null){
        return contract;
      }
    }).map(function(contract){
      return {label: contract.internal_order_number, value: contract.internal_order_number}
    })
    contract_services.unshift({label: "Select All ", value: null})
    a =[];
    contract_services.forEach(function(loc){ 
      x = false
      a.find(function(l){ if(l.label == loc.label){ x = true;}})
      if (!x){
        a.push(loc)
      }
    })
    this.setState({internal_orders: a});
  }

  fetchFreighs(contracts){
    contract_services = contracts.filter(function(contract){
      if( contract.freight_from != null){
        return contract;
      }
    }).map(function(contract){
      return {label: contract.freight_from, value: contract.freight_from}
    })
    contract_services.unshift({label: "Select All ", value: null})
    a =[];
    contract_services.forEach(function(loc){ 
      x = false
      a.find(function(l){ if(l.label == loc.label){ x = true;}})
      if (!x){
        a.push(loc)
      }
    })
    this.setState({freigh_froms: a});
  }

  fetchServices(contracts){
    contract_services = contracts.filter(function(contract){
      if( contract.provided_service_option_id != null){
        return contract;
      }
    }).map(function(contract){
      return {label: contract.service, value: contract.service}
    })
    contract_services.unshift({label: "Select All ", value: null})
    a =[];
    contract_services.forEach(function(loc){ 
      x = false
      a.find(function(l){ if(l.label == loc.label){ x = true;}})
      if (!x){
        a.push(loc)
      }
    })
    this.setState({services: a});
  }
  fetchCompany(contracts){
    contract_companies = contracts.filter(function(contract){
      if( contract.company_id != null){
        return contract;
      }
    }).map(function(contract){
      return {label: contract.company_name, value: contract.company_id}
    })
    contract_companies.unshift({label: "Select All ", value: null})
    a =[];
    contract_companies.forEach(function(loc){ 
      x = false
      a.find(function(l){ if(l.label == loc.label){ x = true;}})
      if (!x){
        a.push(loc)
      }
    })
    this.setState({company_list: a});
  }

  fetCustomers(contracts){
    customer_companies = contracts.filter(function(contract){
      if( contract.customer_id != null){
        return contract;
      }
    }).map(function(contract){
      return {label: contract.customer, value: contract.customer_id}
    })
    customer_companies.unshift({label: "Select All ", value: null})
    a =[];
    customer_companies.forEach(function(loc){ 
      x = false
      a.find(function(l){ if(l.label == loc.label){ x = true;}})
      if (!x){
        a.push(loc)
      }
    })
    this.setState({customer_list: a});
  }

  fetchNames(contracts){
    contract_names = contracts.filter(function(contract){
      if( contract.name != null){
        return contract;
      }
    }).map(function(contract){
      return {label: contract.name, value: contract.name}
    })
    contract_names.unshift({label: "Select All " , value: null})
    a =[];
    contract_names.forEach(function(loc){ 
      x = false
      a.find(function(l){ if(l.label == loc.label){ x = true;}})
      if (!x){
        a.push(loc)
      }
    })
    this.setState({names: a});
  }

  handleGroupSelectC(id, val){   
    this.setState({loading: true, isFetching:true});
    var x = ["company_id", "status",  "type", "customer_id", "provided_service_option_id","name", "invoice_fac","in_order_number","freigh_from", "list_count"]
    var a =[]
    for (var i = 0, l = x.length; i < l; i++) {
      if (x[i] == id) {
        a.push(val.value || val.target.value);
      }
      else
      {
        a.push(this.state[x[i]])
      }
    }
    if(id=='type' || id == 'status'){
      a[0]=null
      a[3]=null
      a[4]=null
      a[5] = null 
      $("#company_id option:first").prop('selected', true);
      $("#in_order_number option:first").prop('selected', true);
      $("#freigh_from option:first").prop('selected', true);
      $("#freigh_from").trigger("chosen:updated")
      $("#invoice_fac option:first").prop('selected', true);
      $("#invoice_fac").trigger("chosen:updated")
      $("#in_order_number").trigger("chosen:updated")
      $("#provided_service_option_id option:first").prop('selected', true);
      $("#customer_id option:first").prop('selected', true);
      $("#company_id").trigger("chosen:updated")
      $("#provided_service_option_id").trigger("chosen:updated")
      $("#customer_id").trigger("chosen:updated")
      $("#name option:first").prop('selected', true);
      $("#name").trigger("chosen:updated")
    }


    provided_service_option_id = this.state.provided_service_option_id == 'null' ? null : this.state.provided_service_option_id || null
    company_id = this.state.company_id == 'null' ? null : (this.state.company_id || null)
    customer_id = this.state.customer_id == 'null' ? null : (this.state.customer_id || null)
    invoice_fac = this.state.invoice_fac == 'null' ? null : (this.state.invoice_fac || null)
    in_order_number = this.state.in_order_number == 'null' ? null : (this.state.in_order_number || null)
    freigh_from = this.state.freigh_from == 'null' ? null : (this.state.freigh_from || null)
    fac = this.state.type == "customer" ? 'invoice_to' : 'invoice_from'
    name = this.state.name || null
    if(id=='name' && ['Select All', 'nil'].includes(val.value || val.target.val()) ){
      a[5] = null
      contract_list = this.state.contracts.filter(function(contract){
        if([null, undefined, 'null', 'nil'].includes(provided_service_option_id) || provided_service_option_id.toString() == contract.service.toString()){
          if([null, undefined, 'null', 'nil'].includes(customer_id) || customer_id.toString() == contract.customer_id.toString()){
            if([null, undefined, 'null', 'nil'].includes(invoice_fac) || invoice_fac.toString() == contract[fac].toString()){
              if([null, undefined, 'null', 'nil'].includes(in_order_number) || contract.internal_order_number.toString() == in_order_number.toString()){
                if([null, undefined, 'null', 'nil'].includes(freigh_from) || contract.freight_from.toString() == freigh_from.toString()){
                  if([null, undefined, 'null', 'nil'].includes(company_id) || contract.company_id.toString() == company_id.toString()){
                    return contract;
                  }
                }
              }
            }
          }
      }})
      this.setState({contract_list: contract_list, company_id: a[0], status: a[1], type: a[2], customer_id: a[3], provided_service_option_id: a[4], name: a[5], invoice_fac: a[6],in_order_number: a[7],freigh_from: a[8], list_count: a[9]});
      //this.handleClick(50,true)
      return
    }else if(id=='name'){
      contract_list = this.state.contracts.filter(function(contract){
        if(![null, undefined].includes(contract.name) && contract.name.toString() == (val.value || val.target.value)){
          if([null, undefined, 'null', 'nil'].includes(company_id) || contract.company_id.toString() == company_id.toString()){
            if([null, undefined, 'null', 'nil'].includes(provided_service_option_id) || provided_service_option_id.toString() == contract.service.toString()){
              if([null, undefined, 'null', 'nil'].includes(customer_id) || customer_id.toString() == contract.customer_id.toString()){
                if([null, undefined, 'null', 'nil'].includes(invoice_fac) || invoice_fac.toString() == contract[fac].toString()){
                  if([null, undefined, 'null', 'nil'].includes(in_order_number) || contract.internal_order_number.toString() == in_order_number.toString()){
                    if([null, undefined, 'null', 'nil'].includes(freigh_from) || contract.freight_from.toString() == freigh_from.toString()){
                      return contract;
                    }
                  }
                }
              }
            }  
          }      
      }})
      this.setState({contract_list: contract_list, company_id: a[0], status: a[1], type: a[2], customer_id: a[3], provided_service_option_id: a[4], name: a[5], invoice_fac: a[6],in_order_number: a[7],freigh_from: a[8], list_count: a[9]});
      //this.handleClick(50,true)
      return
    }
    if(id=='provided_service_option_id' && ['Select All', 'nil'].includes(val.value || val.target.val()) ){
      a[4] = null
      contract_list = this.state.contracts.filter(function(contract){
        if([null, undefined, 'null', 'nil'].includes(company_id) || company_id.toString() == contract.company_id.toString()){
          if([null, undefined, 'null', 'nil'].includes(customer_id) || customer_id.toString() == contract.customer_id.toString()){
            if([null, undefined, 'null', 'nil'].includes(invoice_fac) || invoice_fac.toString() == contract[fac].toString()){
              if([null, undefined, 'null', 'nil'].includes(in_order_number) || contract.internal_order_number.toString() == in_order_number.toString()){
                if([null, undefined, 'null', 'nil'].includes(freigh_from) || contract.freight_from.toString() == freigh_from.toString()){
                  if([null, undefined, 'null', 'nil'].includes(name) || contract.name.toString() == name.toString()){
                    return contract;
                  }
                }
              }
            }
          }
      }})
      this.setState({contract_list: contract_list, company_id: a[0], status: a[1], type: a[2], customer_id: a[3], provided_service_option_id: a[4], name: a[5], invoice_fac: a[6],in_order_number: a[7],freigh_from: a[8], list_count: a[9]});
      //this.handleClick(50,true)
      return
    }else if(id=='provided_service_option_id'){
      contract_list = this.state.contracts.filter(function(contract){
        if(![null, undefined].includes(contract.provided_service_option_id) && contract.service.toString() == (val.value || val.target.value).toString()){
          if([null, undefined, 'null', 'nil'].includes(company_id) || company_id.toString() == contract.company_id.toString()){
            if([null, undefined, 'null', 'nil'].includes(customer_id) || customer_id.toString() == contract.customer_id.toString()){
              if([null, undefined, 'null', 'nil'].includes(invoice_fac) || invoice_fac.toString() == contract[fac].toString()){
                if([null, undefined, 'null', 'nil'].includes(in_order_number) || contract.internal_order_number.toString() == in_order_number.toString()){
                  if([null, undefined, 'null', 'nil'].includes(freigh_from) || contract.freight_from.toString() == freigh_from.toString()){
                    if([null, undefined, 'null', 'nil'].includes(name) || contract.name.toString() == name.toString()){
                      return contract;
                    }
                  }
                }
              }
            }
          }        
      }})
      this.setState({contract_list: contract_list, company_id: a[0], status: a[1], type: a[2], customer_id: a[3], provided_service_option_id: a[4], name: a[5], invoice_fac: a[6],in_order_number: a[7],freigh_from: a[8], list_count: a[9]});
      //this.handleClick(50,true)
      return
    }
    if(id=='company_id' && ['Select All', 'nil'].includes(val.value || val.target.val()) ){
      a[0] = null
      contract_list = this.state.contracts.filter(function(contract){
        if([null, undefined, 'null', 'nil'].includes(provided_service_option_id) || provided_service_option_id.toString() == contract.service.toString()){
          if([null, undefined, 'null', 'nil'].includes(customer_id) || customer_id.toString() == contract.customer_id.toString()){
            if([null, undefined, 'null', 'nil'].includes(invoice_fac) || invoice_fac.toString() == contract[fac].toString()){
              if([null, undefined, 'null', 'nil'].includes(in_order_number) || contract.internal_order_number.toString() == in_order_number.toString()){
                if([null, undefined, 'null', 'nil'].includes(freigh_from) || contract.freight_from.toString() == freigh_from.toString()){
                  if([null, undefined, 'null', 'nil'].includes(name) || contract.name.toString() == name.toString()){
                    return contract;
                  }
                }
              }
            }
          }
      }})
      this.setState({contract_list: contract_list, company_id: a[0], status: a[1], type: a[2], customer_id: a[3], provided_service_option_id: a[4], name: a[5], invoice_fac: a[6],in_order_number: a[7],freigh_from: a[8], list_count: a[9]});
      //this.handleClick(50,true)
      return
    }else if(id=='company_id'){
      contract_list = this.state.contracts.filter(function(contract){
        if(![null, undefined].includes(contract.company_id) && contract.company_id.toString() == (val.value || val.target.value)){
          if([null, undefined, 'null', 'nil'].includes(provided_service_option_id) || provided_service_option_id.toString() == contract.service.toString()){
            if([null, undefined, 'null', 'nil'].includes(customer_id) || customer_id.toString() == contract.customer_id.toString()){
              if([null, undefined, 'null', 'nil'].includes(invoice_fac) || invoice_fac.toString() == contract[fac].toString()){
                if([null, undefined, 'null', 'nil'].includes(in_order_number) || contract.internal_order_number.toString() == in_order_number.toString()){
                  if([null, undefined, 'null', 'nil'].includes(freigh_from) || contract.freight_from.toString() == freigh_from.toString()){
                    if([null, undefined, 'null', 'nil'].includes(name) || contract.name.toString() == name.toString()){
                      return contract;
                    }
                  }
                }
              }
            }
          }        
      }})
      this.setState({contract_list: contract_list, company_id: a[0], status: a[1], type: a[2], customer_id: a[3], provided_service_option_id: a[4], name: a[5], invoice_fac: a[6],in_order_number: a[7],freigh_from: a[8], list_count: a[9]});
      //this.handleClick(50,true)
      return
    }

    if(id=='customer_id' && ['Select All', 'nil'].includes(val.value || val.target.val()) ){
      a[3] = null
      contract_list = this.state.contracts.filter(function(contract){
        if([null, undefined, 'null', 'nil'].includes(company_id) || company_id.toString() == contract.company_id.toString()){
          if([null, undefined, 'null', 'nil'].includes(provided_service_option_id) || provided_service_option_id.toString() == contract.service.toString()){
            if([null, undefined, 'null', 'nil'].includes(invoice_fac) || invoice_fac.toString() == contract[fac].toString()){
              if([null, undefined, 'null', 'nil'].includes(in_order_number) || contract.internal_order_number.toString() == in_order_number.toString()){
                if([null, undefined, 'null', 'nil'].includes(freigh_from) || contract.freight_from.toString() == freigh_from.toString()){
                  if([null, undefined, 'null', 'nil'].includes(name) || contract.name.toString() == name.toString()){
                    return contract;
                  }
                }
              }
            }
          }
      }})
      this.setState({contract_list: contract_list, company_id: a[0], status: a[1], type: a[2], customer_id: a[3], provided_service_option_id: a[4], name: a[5], invoice_fac: a[6],in_order_number: a[7],freigh_from: a[8], list_count: a[9]});
      //this.handleClick(50,true)
      return
    }else if(id=='customer_id'){
      contract_list = this.state.contracts.filter(function(contract){
        if(![null, undefined].includes(contract.customer_id) && contract.customer_id.toString() == (val.value || val.target.value)){
          if([null, undefined, 'null', 'nil'].includes(company_id) || company_id.toString() == contract.company_id.toString()){
            if([null, undefined, 'null', 'nil'].includes(provided_service_option_id) || provided_service_option_id.toString() == contract.service.toString()){
              if([null, undefined, 'null', 'nil'].includes(invoice_fac) || invoice_fac.toString() == contract[fac].toString()){
                if([null, undefined, 'null', 'nil'].includes(in_order_number) || contract.internal_order_number.toString() == in_order_number.toString()){
                  if([null, undefined, 'null', 'nil'].includes(freigh_from) || contract.freight_from.toString() == freigh_from.toString()){
                    if([null, undefined, 'null', 'nil'].includes(name) || contract.name.toString() == name.toString()){
                      return contract;
                    }
                  }
                }
              }
            }
          }        
      }})
      this.setState({contract_list: contract_list, company_id: a[0], status: a[1], type: a[2], customer_id: a[3], provided_service_option_id: a[4], name: a[5], invoice_fac: a[6],in_order_number: a[7],freigh_from: a[8], list_count: a[9]});
      //this.handleClick(50,true)
      return
    }

    if(id=='invoice_fac' && ['Select All', 'nil'].includes(val.value || val.target.val()) ){
      a[6] = null
      contract_list = this.state.contracts.filter(function(contract){
        if([null, undefined, 'null', 'nil'].includes(company_id) || company_id.toString() == contract.company_id.toString()){
          if([null, undefined, 'null', 'nil'].includes(customer_id) || customer_id.toString() == contract.customer_id.toString()){
            if([null, undefined, 'null', 'nil'].includes(provided_service_option_id) || provided_service_option_id.toString() == contract.service.toString()){
              if([null, undefined, 'null', 'nil'].includes(in_order_number) || contract.internal_order_number.toString() == in_order_number.toString()){
                if([null, undefined, 'null', 'nil'].includes(freigh_from) || contract.freight_from.toString() == freigh_from.toString()){
                  if([null, undefined, 'null', 'nil'].includes(name) || contract.name.toString() == name.toString()){
                    return contract;
                  }
                }
              }
            }
          }
      }})
      this.setState({contract_list: contract_list, company_id: a[0], status: a[1], type: a[2], customer_id: a[3], provided_service_option_id: a[4], name: a[5], invoice_fac: a[6],in_order_number: a[7],freigh_from: a[8], list_count: a[9]});
      //this.handleClick(50,true)
      return
    }else if(id=='invoice_fac'){
      contract_list = this.state.contracts.filter(function(contract){
        if(![null, undefined].includes(contract[fac]) && contract[fac].toString() == (val.value || val.target.value)){
          if([null, undefined, 'null', 'nil'].includes(company_id) || company_id.toString() == contract.company_id.toString()){
            if([null, undefined, 'null', 'nil'].includes(customer_id) || customer_id.toString() == contract.customer_id.toString()){
              if([null, undefined, 'null', 'nil'].includes(provided_service_option_id) || provided_service_option_id.toString() == contract.service.toString()){
                if([null, undefined, 'null', 'nil'].includes(in_order_number) || contract.internal_order_number.toString() == in_order_number.toString()){
                  if([null, undefined, 'null', 'nil'].includes(freigh_from) || contract.freight_from.toString() == freigh_from.toString()){
                    if([null, undefined, 'null', 'nil'].includes(name) || contract.name.toString() == name.toString()){
                      return contract;
                    }
                  }
                }
              }
            }
          }        
      }})
      this.setState({contract_list: contract_list, company_id: a[0], status: a[1], type: a[2], customer_id: a[3], provided_service_option_id: a[4], name: a[5], invoice_fac: a[6],in_order_number: a[7],freigh_from: a[8], list_count: a[9]});
      //this.handleClick(50,true)
      return
    }
    if(id=='in_order_number' && ['Select All', 'nil'].includes(val.value || val.target.val()) ){
      a[7] = null
      contract_list = this.state.contracts.filter(function(contract){
        if([null, undefined, 'null', 'nil'].includes(company_id) || company_id.toString() == contract.company_id.toString()){
          if([null, undefined, 'null', 'nil'].includes(customer_id) || customer_id.toString() == contract.customer_id.toString()){
            if([null, undefined, 'null', 'nil'].includes(provided_service_option_id) || provided_service_option_id.toString() == contract.service.toString()){
              if([null, undefined, 'null', 'nil'].includes(invoice_fac) || invoice_fac.toString() == contract[fac].toString()){
                if([null, undefined, 'null', 'nil'].includes(freigh_from) || contract.freight_from.toString() == freigh_from.toString()){
                  if([null, undefined, 'null', 'nil'].includes(name) || contract.name.toString() == name.toString()){
                    return contract;
                  }
                }
              }
            }
          }
      }})
      this.setState({contract_list: contract_list, company_id: a[0], status: a[1], type: a[2], customer_id: a[3], provided_service_option_id: a[4], name: a[5], invoice_fac: a[6],in_order_number: a[7],freigh_from: a[8], list_count: a[9]});
      //this.handleClick(50,true)
      return
    }else if(id=='in_order_number'){
      contract_list = this.state.contracts.filter(function(contract){
        if(![null, undefined].includes(contract.internal_order_number) && contract.internal_order_number.toString() == (val.value || val.target.value)){
          if([null, undefined, 'null', 'nil'].includes(company_id) || company_id.toString() == contract.company_id.toString()){
            if([null, undefined, 'null', 'nil'].includes(customer_id) || customer_id.toString() == contract.customer_id.toString()){
              if([null, undefined, 'null', 'nil'].includes(provided_service_option_id) || provided_service_option_id.toString() == contract.service.toString()){
                if([null, undefined, 'null', 'nil'].includes(invoice_fac) || invoice_fac.toString() == contract[fac].toString()){
                  if([null, undefined, 'null', 'nil'].includes(freigh_from) || contract.freight_from.toString() == freigh_from.toString()){
                    if([null, undefined, 'null', 'nil'].includes(name) || contract.name.toString() == name.toString()){
                      return contract;
                    }
                  }
                }
              }
            }
          }        
      }})
      this.setState({contract_list: contract_list, company_id: a[0], status: a[1], type: a[2], customer_id: a[3], provided_service_option_id: a[4], name: a[5], invoice_fac: a[6],in_order_number: a[7],freigh_from: a[8], list_count: a[9]});
      //this.handleClick(50,true)
      return
    }

    if(id=='freigh_from' && ['Select All', 'nil'].includes(val.value || val.target.val()) ){
      a[8] = null
      contract_list = this.state.contracts.filter(function(contract){
        if([null, undefined, 'null', 'nil'].includes(company_id) || company_id.toString() == contract.company_id.toString()){
          if([null, undefined, 'null', 'nil'].includes(customer_id) || customer_id.toString() == contract.customer_id.toString()){
            if([null, undefined, 'null', 'nil'].includes(provided_service_option_id) || provided_service_option_id.toString() == contract.service.toString()){
              if([null, undefined, 'null', 'nil'].includes(invoice_fac) || invoice_fac.toString() == contract[fac].toString()){
                if([null, undefined, 'null', 'nil'].includes(in_order_number) || contract.internal_order_number.toString() == in_order_number.toString()){
                  if([null, undefined, 'null', 'nil'].includes(name) || contract.name.toString() == name.toString()){
                    return contract;
                  }
                }
              }
            }
          }
      }})
      this.setState({contract_list: contract_list, company_id: a[0], status: a[1], type: a[2], customer_id: a[3], provided_service_option_id: a[4], name: a[5], invoice_fac: a[6],in_order_number: a[7],freigh_from: a[8], list_count: a[9]});
      //this.handleClick(50,true)
      return
    }else if(id=='freigh_from'){
      contract_list = this.state.contracts.filter(function(contract){
        if(![null, undefined].includes(contract.freight_from) && contract.freight_from.toString() == (val.value || val.target.value)){
          if([null, undefined, 'null', 'nil'].includes(company_id) || company_id.toString() == contract.company_id.toString()){
            if([null, undefined, 'null', 'nil'].includes(customer_id) || customer_id.toString() == contract.customer_id.toString()){
              if([null, undefined, 'null', 'nil'].includes(provided_service_option_id) || provided_service_option_id.toString() == contract.service.toString()){
                if([null, undefined, 'null', 'nil'].includes(invoice_fac) || invoice_fac.toString() == contract[fac].toString()){
                  if([null, undefined, 'null', 'nil'].includes(in_order_number) || contract.internal_order_number.toString() == in_order_number.toString()){
                    if([null, undefined, 'null', 'nil'].includes(name) || contract.name.toString() == name.toString()){
                      return contract;
                    }
                  }
                }
              }
            }
          }        
      }})
      this.setState({contract_list: contract_list, company_id: a[0], status: a[1], type: a[2], customer_id: a[3], provided_service_option_id: a[4], name: a[5], invoice_fac: a[6],in_order_number: a[7],freigh_from: a[8], list_count: a[9]});
      //this.handleClick(50,true)
      return
    }
    this.setState({company_id: a[0], status: a[1], type: a[2], customer_id: a[3], provided_service_option_id: a[4], name: a[5], invoice_fac: a[6],in_order_number: a[7],freigh_from: a[8], list_count: a[9]}, () => {this.componentWillMount()});
  };
  // handleClick(count, from_api=false){
  //   a = [50, 100, 250, 500]   
  //   a.forEach(function(s) {
  //   if(count != s){ 
  //     $("#"+s.toString()).prop("checked", false)
  //   }else{
  //     $("#"+s.toString()).prop("checked", true)
  //   }})  
  //   if(from_api){
  //     all_tasks = this.state.contract_list.slice()
  //   }
  //   else if($("#id").val() == "nil" || $("#id").val() == null)
  //   {
  //     company_id = this.state.company_id == 'null' ? null : (this.state.company_id || null)
  //     customer_id = this.state.customer_id == 'null' ? null : (this.state.customer_id || null)
  //     provided_service_option_id = this.state.provided_service_option_id == 'null' ? null : (this.state.customer_id || null)
  //     invoice_fac = this.state.invoice_fac == 'null' ? null : (this.state.invoice_fac || null)
  //     fac = this.state.type == "customer" ? 'invoice_to' : 'invoice_from'
  //     in_order_number = this.state.in_order_number == 'null' ? null : (this.state.in_order_number || null)
  //     freigh_from = this.state.freigh_from == 'null' ? null : (this.state.freigh_from || null)
  //     name = this.state.name == 'null' ? null : (this.state.name || null)
  //     all_tasks = this.state.contracts.filter(function(contract){
  //       if([null, undefined, 'null', 'nil'].includes(company_id) || company_id.toString() == contract.company_id.toString()){
  //         if([null, undefined, 'null', 'nil'].includes(customer_id) || customer_id.toString() == contract.customer_id.toString()){
  //           if([null, undefined, 'null', 'nil'].includes(provided_service_option_id) || provided_service_option_id.toString() == contract.service.toString()){
  //             if([null, undefined, 'null', 'nil'].includes(invoice_fac) || (contract[fac] != null && invoice_fac.toString() == contract[fac].toString())){
  //               if([null, undefined, 'null', 'nil'].includes(in_order_number) || contract.internal_order_number.toString() == in_order_number.toString()){
  //                 if([null, undefined, 'null', 'nil'].includes(freigh_from) || contract.freight_from.toString() == freigh_from.toString()){
  //                   if([null, undefined, 'null', 'nil'].includes(name) || contract.name.toString() == name.toString()){
  //                     return contract;
  //                   }
  //                 }
  //               }
  //             }
  //           }
  //         }        
  //     }})
  //   }
  //   else
  //   {
  //     all_tasks = this.state.contract_list.slice()
  //   }
  //   tasks = all_tasks.splice(0, count);
  //   this.setState({contract_list: tasks})  
  // }

  handleBack(){
    if( this.state.type == 'customer'){
      javascript:location.href =  window.location.href.replace(/contracts.*/,"contracts?type=customer");
    } else{
      javascript:location.href =  window.location.href.replace(/contracts.*/,"contracts?type=vendor");
    }
  }
  render() {
    return (
      <div className="">   
      <AuthProvider>     
        <ContractSelectionList company_id={this.state.company_id} status_list={this.state.status_list} types={this.state.types} customer_id={this.state.customer_id} 
        services={this.state.services} status={this.state.status} provided_service_option_id={this.state.provided_service_option_id} name={this.state.name} customer_list={this.state.customer_list}
        company_list={this.state.company_list} type={this.state.type} handleBack={this.handleBack.bind(this)} handleGroupSelectC={this.handleGroupSelectC.bind(this)} names={this.state.names}
        invoice_codes={this.state.invoice_codes} invoice_facility={this.state.invoice_fac == 'null' ? null : (this.state.invoice_facility)} internal_orders={this.state.internal_orders} in_order_number={this.state.in_order_number}
        freigh_from={this.state.freigh_from} freigh_froms={this.state.freigh_froms} name={this.state.name} names={this.state.names}/>
        <br/>
        <span>Rows: &nbsp;50:<input id="50" value={50} type="checkbox" onChange={this.handleGroupSelectC.bind(this, 'list_count')} checked={this.state.list_count == 50}/>&nbsp;&nbsp;&nbsp;100:
          <input id="100" value={100} type="checkbox" onChange={this.handleGroupSelectC.bind(this, 'list_count')} checked={this.state.list_count == 100}/> &nbsp;&nbsp;&nbsp;250:
          <input id="250" value={250} type="checkbox" onChange={this.handleGroupSelectC.bind(this, 'list_count')} checked={this.state.list_count == 250}/> 
            &nbsp;&nbsp;&nbsp;500:<input id="500" value={500} type="checkbox" onChange={this.handleGroupSelectC.bind(this, 'list_count')} checked={this.state.list_count == 500}/>
        </span> 
        <ContractHead className="data zebra"
        contract_list={this.state.contract_list}
        columnsList={this.state.columnsList}
        type={this.state.type}
        updateDataOnSort = {(sz1ortedData)=> this.updateDataOnSort(sortedData)}
        />
        </AuthProvider>
      </div>
    );
  }
}

class ContractSelectionList extends React.Component {
  render() {
    handleGroupSelectC = this.props.handleGroupSelectC;
    company_list = this.props.company_list
    return(
    <div> 
     <span>
    <h2 className="left"> Manage Contracts </h2>
      <a href="#" style={{ color: '#B4593D'}} className="right" onClick={this.props.handleBack.bind(this)}>« Back</a> </span>
    <form className="full_width ">
      <table className="invisible_table three_col" style={{"width": '100%'}}>
        <tbody>
        <tr style={{width: '100%'}}>
          <td><Chosen id="type" defaultVal={this.props.type} type="type" items={this.props.types} label={<b style={{width: '150px', float: 'left'}}>Contract Type:</b>} width="150px" label_width='150px'
            onChange={this.props.handleGroupSelectC.bind(this, 'type')} />
          </td>
          <td>
            <Chosen id="status" type="status" defaultValue={this.props.status} items={this.props.status_list} label={<b style={{width: '150px', float: 'left'}}>Contract Status:</b>} width="150px" 
            onChange={this.props.handleGroupSelectC.bind(this, 'status')} />
          </td>
          <td>
            <Chosen id="name" defaultVal={this.props.name} type="name" items={this.props.names} label={<b style={{width: '150px', float: 'left'}}>Name:</b>} width="150px" 
            onChange={this.props.handleGroupSelectC.bind(this, 'name')} />
          </td>
        </tr>
        <tr style={{width: '100%'}}>
          {this.props.type == 'general' ? '' :
          (<td>
            <Chosen id="company_id" defaultVal={this.props.company_id} type="customers" items={company_list}
            label={<b style={{width: '150px', float: 'left'}}>{this.props.type == 'customer' ? "Customer:" : (this.props.type = 'vendor' ? "Vendor:" : "")}</b>} 
            width="150px" onChange={this.props.handleGroupSelectC.bind(this, 'company_id')}/>
          </td>)}
          <td>
            <Chosen id="provided_service_option_id" defaultVal={this.props.provided_service_option_id} type="provided_service_option_id" items={this.props.services} label={<b style={{width: '150px', float: 'left'}}>Contract Service:</b>} width="150px" 
            onChange={this.props.handleGroupSelectC.bind(this, 'provided_service_option_id')} />
          </td>
          <td>
            {this.props.type == 'vendor' ? 
            (<Chosen id="customer_id" defaultVal={this.props.customer_id} type="customer" items={this.props.customer_list} label={<b style={{width: '150px', float: 'left'}}>Original Customer: </b>} width="150px" 
            onChange={this.props.handleGroupSelectC.bind(this, 'customer_id')} />) : ''}
          </td>
        </tr>
        <tr style={{width: '100%'}}>
          {(this.props.type == "customer" || this.props.type == "vendor") ?
          (<td>
            <Chosen id="invoice_fac" defaultVal={this.props.invoice_facility} type="invoice_fac" items={this.props.invoice_codes} label={<b style={{width: '150px', float: 'left'}}>{this.props.type == 'customer' ? "Invoice To: " : (this.props.type == 'vendor' ? "Invoice From" : '')}</b>} width="150px" 
            onChange={this.props.handleGroupSelectC.bind(this, 'invoice_fac')} />
          </td>) : ''}
          {this.props.type == 'general' ? '' :
          (<td>
            <Chosen id="in_order_number" defaultVal={this.props.in_order_number} type="in_order_number" items={this.props.internal_orders} label={<b style={{width: '150px', float: 'left'}}>Internal Order</b>} width="150px" 
            onChange={this.props.handleGroupSelectC.bind(this, 'in_order_number')} />
          </td>)}
          {this.props.type == 'general' ? '' :
          (<td>
            <Chosen id="freigh_from" defaultVal={this.props.freigh_from} type="freigh_from" items={this.props.freigh_froms} label={<b style={{width: '150px', float: 'left'}}>Freight Charge From</b>} width="150px" 
            onChange={this.props.handleGroupSelectC.bind(this, 'freigh_from')} />
          </td>)}
        </tr>
        </tbody>
      </table><br/> 
    </form>
    </div>
    );
  }
}

class ContractHead extends React.Component {
  render() {
    type = this.props.type
    var product = this.props.loading ? (
          <React.Fragment><tr>
          {this.props.columnsList.length.map(function(i){
            return (<td></td>)
          })}
          </tr>
          </React.Fragment>
        ) : ((this.props.contract_list.length == 0) ? 
        (<tr><td colSpan='10'><center>No Data Found</center></td></tr>) : 
        this.props.contract_list.map(function(product, index) {
          if (product.id.toString().indexOf("") === -1) {
            return;
          }
          return (<ContractTable product={product} key={product.id} type={type} 
                    edit_privileges = {type == "vendor" ?  "edit_vendor_contract" : "edit_customer_contract"}
                    view_privileges = {type == "vendor" ?  "view_vendor_contract" : "view_customer_contract"}/>)
    }))
    return (
      <div> 
        <SXSortedTable
          tableClassName = {this.props.className}
          updateDataOnSort = {(sortedData)=>this.props.updateDataOnSort(sortedData)}
          columns = {this.props.columnsList}
          items = {this.props.contract_list}
          body = {product}
        />
        </div>
    );
  }
}

class ContractTable extends React.Component {
  
  render() {

    return (
      
      <tr>
        <AuthContext.Consumer>
          {({login, privileges, company_id, login_details}) => (
              <td>
                {
                  privileges.includes(this.props.edit_privileges) ? (
                              <a href={window.location.href.replace(/manage_contracts.*/, this.props.product.id)+"/edit_rates" + "?type=" + this.props.type} data-popup="true" target="_blank">
                              {this.props.product.name}</a>
                  ) :
                  (privileges.includes(this.props.view_privileges) ? 
                              (<a href={window.location.href.replace(/manage_contracts.*/, this.props.product.id)+"/show_rates" + "?type=" + this.props.type} data-popup="true" target="_blank">
                              {this.props.product.name}</a>)                    
                              : (this.props.product.name) 
                  )            
            
                }
              </td>
                      )}
        </AuthContext.Consumer> 
      
        
        <td>
         {this.props.product.company_name} {this.props.product.hold_status ? 
          (<img alt="On Hold" class="tipsy_tag_html" src="/assets/lock-orange.png" title={this.props.product.hold_status}></img>) : null}
        </td>
        <td>
          {this.props.product.start_date}
        </td>
        <td>
          {this.props.product.end_date}
        </td>
        <td>
          {this.props.product.internal_order_number}
        </td>
        {this.props.type == "customer" ? 
          (<td>{this.props.product.invoice_to}</td>) : 
          (this.props.type == "vendor" ? 
            (<td>{this.props.product.invoice_from}</td>) : null)
        }
        {this.props.type == "vendor" ? (<td>{this.props.product.customer}</td>) : null}
        <td>
          {this.props.product.service}
        </td>
        <td>
          {this.props.product.payment_mode}
        </td>
        <td>
          {this.props.product.priority}
        </td>
        <td>
          {this.props.product.freight_from}
        </td>
      </tr>
      
    );
  }
}