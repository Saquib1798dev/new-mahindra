class SupplementaryServiceOrderForm extends React.Component {
  constructor(props) {
    super(props);

    let today = getToday();
    this.state = {
      service_category_name: this.props.service_category_name,
      pss_requests: { pss_request:  {url: this.props.provided_for_type ? "/uiapi/supplementary_service_orders/get_pss_for_category?service_category_name=".concat(this.props.service_category_name).concat("&provided_for_type=").concat(this.props.provided_for_type).concat("&provided_for_id=").concat(this.props.provided_for_id) : "/uiapi/supplementary_service_orders/get_pss_for_category?service_category_name=".concat(this.props.service_category_name) } },
      vendor_request_url: "/uiapi/supplementary_service_orders/get_vendors_for_pss?provided_service_option_id=", 
      vendor_requests: {}, 
      customer_request_url: "/uiapi/supplementary_service_orders/get_customers_for_pss?provided_service_option_id=",
      customer_requests: {},
      provided_for_detail_request_url: "/uiapi/supplementary_service_orders/get_provided_for_detail?",
      provided_for_detail_requests: {},
      vendor_requests:{},
      facilities_request_url: "/uiapi/supplementary_service_orders/get_facilities_for_self_and_customer?customer_id=",
      facilities_requests:{},
      customer_facilities_request_url: "/uiapi/supplementary_service_orders/get_facilities_for_customer?customer_id=",
      customer_facilities_requests:{},
      service_item_request_url: "/uiapi/supplementary_service_orders/get_service_items?provided_service_option_id=",
      service_items_requests:{},
      create_request:  {url: "/uiapi/supplementary_service_orders/", method:"POST" , body: null, id: "supplementary_service_order_create_request"},
      
      update_request: {url: "/uiapi/supplementary_service_orders/".concat(this.props.id), method:"PUT", body:null, id:"supplementary_service_order_upate_request"},
      provided_service_option_id: '', 
      service_provider_id: '',
      customer_id: '',
      facility_id: '',
      customer_facility_id: '',
      providedServiceOptionSelectList: [], 
      customerList: [],
      vendorList:[],
      facilitiesList:[],
      customer_facilities_list:[],
      executedFacilitiesList:[],
      default_facility_id: '',
      serviceItemsList: [],
      showErrors: false,
      serviceItemsTableVars: 
                          [{table_header: "Service Item", api_field:"service_item", input: false}, 
                          {table_header: "Unit Type", api_field:"unit_type", input: false},
                          {table_header: "Units", api_field:"units", default_value:0, input:true},
               
                         ],
      serviceOrder:{
                          number: '',
                          service_provider_id:'',
                          customer_id:'',
                          provided_service_option_id:'',
                          executed_facility_id:'',
                          customer_facility_id:'',
                          supplementary_service_order_lines_attributes:[],
                          applicable_start_date:null,
                          applicable_end_date:null,
                          provided_for_type: this.props.provided_for_type,
                          provided_for_id: this.props.provided_for_id,
                          customer_reference:'',
                          vendor_reference:'',
                          ref_1:'',
                          ref_2:'',
                          ref_3:'',
                          ref_4:'',
                          ref_5:'',
                          start_date:'',
                          requested_completion_date: today,
                          notes:''
              },
      errors: {
                          provided_service_option_id:'Please select a service!',
                          customer_id:'Please select a customer!',
                          executed_facility_id:'Please select a facility!',
                          customer_facility_id:'',
                          requested_completion_date: '',
                          applicable_start_date:'',
                          applicable_end_date:'',
                          units: []
                          
              },
        provided_by_vendor: false ,//by default
        label_for_ref_1: "",
        label_for_ref_2: "",
        label_for_ref_3: "",
        label_for_ref_4: "",
        label_for_ref_5: "",
       
        applicable_date_mandatory: false,
        is_inter_branch : false,
        showToast: false,
        toastMessage:'',
        vendor_bill_invoice_status:'',
        customer_bill_invoice_status:''
        

    }
    if (this.props.view == "edit" && this.props.id)
    {
      this.state.pss_requests.edit_request =  {url: "/uiapi/supplementary_service_orders/".concat(this.props.id) };

     }
     this.focus = this.focus.bind(this);

   
  }

  focus(){
    window.scrollTo(0, 0);
  }
 
  
  updateState(name, value){
    
    let errors = this.state.errors;
    let applicable_start_date_error_str = '';
    let applicable_end_date_error_str= '';
    switch (name) {
    case 'provided_service_option_id': 
      errors.provided_service_option_id = 
        value ===''
          ? 'Service cannot be blank!'
          : '';
      break;
    case 'applicable_start_date': 
    applicable_start_date_error_str = value === null ? 'Please choose a date' :'';
      errors.applicable_start_date = 
        isDate(value).concat(applicable_start_date_error_str) ;
        break;
      case 'applicable_end_date': 
      applicable_end_date_error_str = value === null ? 'Please choose a date' :'';
      errors.applicable_end_date = 
        isDate(value).concat(applicable_end_date_error_str) ;
      break;
      case 'customer_id':
      errors.customer_id = value === ''?'Please select a customer!':'';
      break;
      case 'executed_facility_id':
      errors.executed_facility_id = value ===''? 'Please select a facility!':'';
      break;
      case 'customer_facility_id':
      errors.customer_facility_id = value ==='' && this.state.is_inter_branch ? 'Please select a customer facility!':'';
      break;
      case 'start_date': 
      errors.start_date = 
        isDate(value) ;
        break;
      case 'requested_completion_date': 
      errors.requested_completion_date = 
        isDate(value) ;
      break;
    default:
      break;
    }
    this.setState(prevState => ({errors, 
       serviceOrder:{
                  ...prevState.serviceOrder,
                  [name]: value
                },
                showErrors: false
    }));
    
  }

  handleChangeOfProvidedServiceOption(e, company_id) {
    let value = e.target.value;
    let name = e.target.name;

    var list = this.state.providedServiceOptionSelectList;
    const obj = list.find((opt) => {return opt["value"] == value})

    let _customer_id = obj.is_inter_branch ? company_id : '';

    this.setState({service_items_requests:{ service_item_request:{url: this.state.service_item_request_url.concat(value)}}});  
    if (this.props.provided_for_type) { 
      this.setState({ provided_for_detail_requests: { provided_for_detail_request: {url: this.state.provided_for_detail_request_url + "provided_for_type=" + this.props.provided_for_type + "&provided_for_id=" + this.props.provided_for_id + "&provided_service_option_id="+value } } } );
    }
    else
    {
      if(obj.is_inter_branch || obj.provided_to_customer)
      {
        this.setState({customer_facilities_requests: {customer_facility_request:{url: this.state.customer_facilities_request_url.concat(_customer_id)}}});
      }
      else{
        this.setState({customer_facilities_requests:{}});
      }
      
      this.setState({facilities_requests: {facility_request:{url: this.state.facilities_request_url.concat(value)}}});
    }
    if(!obj.is_inter_branch)
    {
      if (!this.props.provided_for_type)
      {
        this.setState({ customer_requests: { customer_request: {url: this.state.customer_request_url.concat(value) } } } );
      }
      this.setState({ vendor_requests: { vendor_request: {url: this.state.vendor_request_url.concat(value) } } } );
      
    }
    else{
      this.setState({customer_requests:{}});
      this.setState({vendor_requests:{}});
    }
    
    
    this.setState(
      {
      // We could have created a state like ps_attributes and set completely object. But this is again used in WillMount. Will rewrite some part of this code after rewrting willMount(deprecated)
          provided_by_vendor: obj.provided_by_vendor,
          provided_to_customer: obj.provided_to_customer, 
          billed_by_vendor: obj.billed_by_vendor,
          billed_to_customer: obj.billed_to_customer,
          label_for_ref_1: obj.label_for_ref_1,
          label_for_ref_2: obj.label_for_ref_2,
          label_for_ref_3: obj.label_for_ref_3,
          label_for_ref_4: obj.label_for_ref_4, 
          label_for_ref_5: obj.label_for_ref_5,
          applicable_date_mandatory: obj.applicable_date_mandatory,
          is_inter_branch: obj.is_inter_branch
         });
    
    this.setState(prevState=>({
                          ...prevState,
                          errors:{
                            ...prevState.errors,
                            customer_id: this.props.provided_for_type || obj.is_inter_branch  ? '': 'Please select a customer!',
                            //executed_facility_id:'Please select a facility!',
                            customer_facility_id: obj.is_inter_branch ? 'Please select customer facility': '',
                            applicable_start_date: obj.applicable_date_mandatory ? 'Please select effective start date' : '',
                            applicable_end_date: obj.applicable_date_mandatory ? 'Please select effective end date': ''}}));
    this.updateState(e.target.name, value);
    if(obj.is_inter_branch)
    {
      this.updateState('customer_id', company_id);
      this.updateState('service_provider_id', company_id);
      
    }
    else{
      this.updateState('service_provider_id', '');
    }
  }

  handleChangeOfCustomer(e)
  {
    let value = e.target.value;
    this.setState({facilities_requests:{facility_request:{url: this.state.facilities_request_url.concat(value).concat("&service_provider_id=").concat(this.state.serviceOrder.service_provider_id).concat("&company_id=").concat(this.state.serviceOrder.company_id)}}});
    if(this.state.is_inter_branch || this.state.provided_to_customer)
    {
      this.setState({customer_facilities_requests: {customer_facility_request:{url: this.state.customer_facilities_request_url.concat(value)}}});
    }
    else{
        this.setState({customer_facilities_requests:{}});
    }
    this.updateState(e.target.name, value);
  }
  handleChangeOfVendor(e){
    let value = e.target.value;
    this.setState({facilities_requests:{facility_request:{url: this.state.facilities_request_url.concat(this.state.serviceOrder.customer_id).concat("&service_provider_id=").concat(value).concat("&company_id=").concat(this.state.serviceOrder.company_id)}}});
    this.updateState(e.target.name, value);

  }
 
  handleChangeOfExecutedFacility(e){
    let value = e.target.value;
    this.updateState(e.target.name, value);
  }

  handleChangeOfCustomerFacility(e){
    let value = e.target.value;
    this.updateState(e.target.name, value);
  }

  onChangeOfInput(e){
   this.updateState(e.target.name, e.target.value);
  }
 
  onChangeOfServiceItems(e, selectedRow, index)
  {
      let value= e.target.value;
      let name = e.target.name;
      let errors = this.state.errors;
      let service_order_lines= [...this.state.serviceOrder.supplementary_service_order_lines_attributes];
     
      if(selectedRow.supplementary_service_order_line.allow_float)
      {
       
        if(isPositiveFloat(value))
        {
          service_order_lines[e.target.id][name] = parseFloat(value);
          errors.units[index] = '';
        }
        else{
          //allow only positive floats
           errors.units[index] = "Please enter a positive decimal number";
        }
      }
      else
      {
        
        if(isPositiveInteger(value))
        {
          service_order_lines[e.target.id][name] = parseInt(value);
          errors.units[index] = '';
        }
        else{
              //error..only positive whole numbers are allowed
          errors.units[index] = "Please enter a positive whole number";
        }
      }
      
      
     this.setState(prevState => ({
        ...prevState,
        errors,
        serviceOrder:{
          ...prevState.serviceOrder,
          supplementary_service_order_lines_attributes: service_order_lines
          
        },
        showErrors: false
       
      }));

  }

  formMount(resp, hadError, company_id) {
    if (!hadError) {
      let providedServiceOptionSelectList = [];
      providedServiceOptionSelectList.push({value:'', label: 'Select Service'});
      resp.pss_request.response.provided_service_options.map((pso, index) => {
        temp = pso.provided_service_option;
        temp.value = temp.id;
        temp.label = temp.custom_name;
        providedServiceOptionSelectList.push(temp);
      });
      this.setState({providedServiceOptionSelectList: providedServiceOptionSelectList});
      if(this.props.id && this.props.view == "edit")
      {
         let provided_service_option_id = resp.edit_request.response.supplementary_service_order.provided_service_option_id;
         let serviceOrder = resp.edit_request.response.supplementary_service_order;
         this.setState({serviceOrder: resp.edit_request.response.supplementary_service_order,
                        errors:{
                                provided_service_option_id:'',
                                customer_id:'',
                                executed_facility_id:'',
                                customer_facility_id: '',
                                requested_completion_date: ''
                        },
                        provided_by_vendor: resp.edit_request.response.supplementary_service_order.service_provided_by_vendor,
                        provided_to_customer: resp.edit_request.response.supplementary_service_order.service_provided_to_customer,
                        billed_by_vendor: resp.edit_request.response.supplementary_service_order.service_billed_by_vendor,
                        billed_to_customer: resp.edit_request.response.supplementary_service_order.service_billed_to_customer,
                        customer_id: resp.edit_request.response.supplementary_service_order.customer_id,
                        service_provider_id: resp.edit_request.response.supplementary_service_order.service_provider_id,
                        facility_id: resp.edit_request.response.supplementary_service_order.facility_id,
                        executed_facility_id: resp.edit_request.response.supplementary_service_order.executed_facility_id,
                        customer_facility_id: resp.edit_request.response.supplementary_service_order.customer_facility_id,
                        provided_service_option_id: resp.edit_request.response.supplementary_service_order.provided_service_option_id,
                        vendor_bill_invoice_status: resp.edit_request.response.supplementary_service_order.vendor_supplementary_service_order_bill? (resp.edit_request.response.supplementary_service_order.vendor_supplementary_service_order_bill.invoice? resp.edit_request.response.supplementary_service_order.vendor_supplementary_service_order_bill.invoice.status : '') : '',
                        customer_bill_invoice_status: resp.edit_request.response.supplementary_service_order.customer_supplementary_service_order_bill? (resp.edit_request.response.supplementary_service_order.customer_supplementary_service_order_bill.invoice? resp.edit_request.response.supplementary_service_order.customer_supplementary_service_order_bill.invoice.status : '') : ''  });
         this.setState({ vendor_requests: { vendor_request: {url: this.state.vendor_request_url.concat(provided_service_option_id) } } } );
         this.setState({facilities_requests:{facility_request:{url: this.state.facilities_request_url.concat(resp.edit_request.response.supplementary_service_order.customer_id).concat("&service_provider_id=").concat(resp.edit_request.response.supplementary_service_order.service_provider_id).concat("&company_id=").concat(resp.edit_request.response.supplementary_service_order.company_id)} } });
         this.setState({customer_facilities_requests:{customer_facility_request:{url: this.state.customer_facilities_request_url.concat(resp.edit_request.response.supplementary_service_order.customer_id) } } });
         this.setSupplementaryServiceOrderLines(resp.edit_request.response.supplementary_service_order.supplementary_service_order_lines);
         this.setState({provided_for_url: resp.edit_request.response.supplementary_service_order.provided_for_url});
         this.setState({provided_for_summary: resp.edit_request.response.supplementary_service_order.provided_for_summary});
         this.setState({
                        label_for_ref_1: serviceOrder.service_label_for_ref_1,
                        label_for_ref_2: serviceOrder.service_label_for_ref_2,
                        label_for_ref_3: serviceOrder.service_label_for_ref_3,
                        label_for_ref_4: serviceOrder.service_label_for_ref_4,
                        label_for_ref_5: serviceOrder.service_label_for_ref_5,
                        applicable_date_mandatory: serviceOrder.provided_service_option_applicable_dates_mandatory,
                        is_inter_branch: serviceOrder.provided_service_option_is_inter_branch
         });
         this.setState(prevState=> (
                      {
                        ...prevState,
                        errors:{
                            ...prevState.errors,
                            applicable_start_date: serviceOrder.provided_service_option_applicable_dates_mandatory && serviceOrder.applicable_start_date == null ? 'Please select effective start date' : '',
                            applicable_end_date: serviceOrder.provided_service_option_applicable_dates_mandatory && serviceOrder.applicable_end_date == null ? 'Please select effective end date': ''
                      }}));
        
       
      }

    }
  }

  customerRequestSelectMount(resp, hadError, company_id) {
      if (!hadError) {
        let customerList = [];
        if(!this.state.provided_to_customer && resp.customer_request.response.companies.length == 1 && company_id == resp.customer_request.response.companies[0].company.id)
        {
          
          this.setState({facilities_requests:{facility_request:{url: this.state.facilities_request_url.concat(resp.customer_request.response.companies[0].company.id).concat("&service_provider_id=").concat(this.state.serviceOrder.service_provider_id).concat("&company_id=").concat(this.state.serviceOrder.company_id)}}});
          if(this.state.is_inter_branch || this.state.provided_to_customer)
          {
            this.setState({customer_facilities_requests:{customer_facility_request:{url: this.state.customer_facilities_request_url.concat(resp.customer_request.response.companies[0].company.id) } } });
          }
          else{
            this.setState({customer_facilities_requests:{}});
          }
          
          this.updateState('customer_id', resp.customer_request.response.companies[0].company.id);
        }
        else{
        customerList.push({value: '', label: 'Select Customer'});
        this.updateState('customer_id', '');
        
      }
      resp.customer_request.response.companies.map((company, index) => 
          customerList.push({
            value: company.company.id, 
            label: company.company.name
          })
        );
      this.setState({customerList: customerList});
      
    }
  }

  providedForDetailMount(resp, hadError, company_id) {
    if (!hadError) {
      
      if(!this.state.is_inter_branch)
      {
        let customerList = [];
               
          if(resp.provided_for_detail_request.response.provided_for.customers.length == 1 && resp.provided_for_detail_request.response.provided_for.customers[0].customer.should_be_default_option == true)
          {
            if(this.state.provided_to_customer)
            {
              this.setState({customer_facilities_requests:{customer_facility_request:{url: this.state.customer_facilities_request_url.concat(resp.provided_for_detail_request.response.provided_for.customers[0].customer.id) } } });
            }
            else{
              this.setState({customer_facilities_requests:{} });
            }
            
            this.setState({facilities_requests:{facility_request:{url: this.state.facilities_request_url.concat(resp.provided_for_detail_request.response.provided_for.customers[0].customer.id).concat("&service_provider_id=").concat(this.state.serviceOrder.service_provider_id).concat("&company_id=").concat(this.state.serviceOrder.company_id)}}});
            this.updateState('customer_id', resp.provided_for_detail_request.response.provided_for.customers[0].customer.id);
          }
          else{
          customerList.push({value: '', label: 'Select Customer'});
          this.updateState('customer_id', '');//dummy the customer id for the sake of error
        }
        resp.provided_for_detail_request.response.provided_for.customers.map((company, index) => 
            customerList.push({
              value: company.customer.id, 
              label: company.customer.name
            })
          );
        this.setState({customerList: customerList});
      }
      else{
        this.updateState('customer_id', company_id);
        this.setState({customer_facilities_requests:{customer_facility_request:{url: this.state.customer_facilities_request_url.concat(company_id) } } });
        this.setState({facilities_requests:{facility_request:{url: this.state.facilities_request_url.concat(company_id).concat("&service_provider_id=").concat(this.state.serviceOrder.service_provider_id).concat("&company_id=").concat(this.state.serviceOrder.company_id)}}});
      }
      this.updateState('provided_for_type', resp.provided_for_detail_request.response.provided_for.provided_for_type);
      this.updateState('provided_for_id', resp.provided_for_detail_request.response.provided_for.id);
      this.setState({provided_for_url: resp.provided_for_detail_request.response.provided_for.url});
      this.setState({provided_for_summary: resp.provided_for_detail_request.response.provided_for.provided_for_summary});
    }
  }

  vendorRequestSelectMount(resp, hadError){
    if(!hadError){
      let vendorList = [];
      vendorList.push({value:'', label: 'Select Vendor'});
      resp.vendor_request.response.companies.map((company, index) => 
        vendorList.push({value: company.company.id, label: company.company.name}));
      let defaultVendor = this.state.serviceOrder.service_provider_id ? this.state.serviceOrder.service_provider_id: vendorList[0].value;
      this.setState({vendorList: vendorList, defaultVendor: defaultVendor});
    }
  }

  facilityRequestSelectMount(resp, hadError){
    if(!hadError)
    {
      let facilitiesList=[];
      
      facilitiesList.push({value:'', label: 'Select Facility'});
            
      resp.facility_request.response.facilities.map((facility, index) => 
        facilitiesList.push({value: facility.facility.id, label: facility.facility.company_name + ": " + facility.facility.name}));
      this.setState({facilitiesList: facilitiesList, executedFacilitiesList: facilitiesList});
      this.setState({default_facility_id: resp.facility_request.response.default_facility_id});
      this.updateState("executed_facility_id", resp.facility_request.response.default_facility_id);
    }
   
  }

 customerFacilityRequestSelectMount(resp, hadError){
    if(!hadError)
    {
      let customerFacilitiesList=[];
      
      customerFacilitiesList.push({value:'', label: 'Select Facility'});
      
      
      resp.customer_facility_request.response.facilities.map((facility, index) => 
        customerFacilitiesList.push({value: facility.facility.id, label: facility.facility.company_name + ": " + facility.facility.name}));
      this.setState({customerFacilitiesList: customerFacilitiesList});
      
    }
   
  }
  
  setUpUnitsErrorsList(numberOfItems)
  {
    let errorList = [];
    for(let i=0; i < numberOfItems;i++)
    {
      errorList.push('');
    }
    
    this.setState(prevState=> ({
      errors:{
        ...prevState.errors,
        units: errorList
      }

    }));
  }
  setSupplementaryServiceOrderLines(list)
  {
    
     let serviceItemsList=[];
      let supplementary_service_order_lines = [];
      this.setUpUnitsErrorsList(list.length);
      list.map((service_item, index)=>
        serviceItemsList.push({supplementary_service_order_line: 
          {
            id: service_item.id,
            service_item_id: service_item.service_item_id, 
            supplementary_service_order_id: service_item.supplementary_service_order_id,
            service_item: service_item.service_item.display_name, 
            unit_type: service_item.unit_type,
            units: (service_item.units)? service_item.units : 0,
            allow_float: service_item.service_item.allow_float_for_unit_type,
            units_completed: (service_item.units_completed) ? service_item.units_completed :0 
             }})
        
        );
      
      list.map((service_item, index)=>
        supplementary_service_order_lines.push( 
          { id: service_item.id,
            service_item_id: service_item.service_item_id,  
            supplementary_service_order_id: service_item.supplementary_service_order_id,
             unit_type: service_item.unit_type,
             units: (service_item.units)? service_item.units : 0,
             units_completed: (service_item.units_completed) ? service_item.units_completed :0
             })
        
        );
      //this is super ridiculous

      this.setState(prevState =>({
        ...prevState,
        
        serviceItemsList: serviceItemsList,
        serviceOrder:{

            ...prevState.serviceOrder,
            supplementary_service_order_lines_attributes: supplementary_service_order_lines
          }
        }
          ));
  }

  serviceItemsRequestMount(resp, hadError){

    if(!hadError){
      let serviceItemsList=[];
      let supplementary_service_order_lines = [];
      this.setUpUnitsErrorsList(resp.service_item_request.response.service_items.length);
      resp.service_item_request.response.service_items.map((service_item, index)=>
          serviceItemsList.push({supplementary_service_order_line: 
          {service_item_id: service_item.service_item.id, 
            service_item: service_item.service_item.name, 
            unit_type: service_item.service_item.unit_type,
            units: (service_item.service_item.units)? service_item.service_item.units : 0 ,
            allow_float: service_item.service_item.allow_float_for_unit_type,
            units_completed: (service_item.service_item.units_completed) ? service_item.service_item.units_completed :0
             }})
        
        );
      resp.service_item_request.response.service_items.map((service_item, index)=>
        supplementary_service_order_lines.push( 
          {service_item_id: service_item.service_item.id, 
             unit_type: service_item.service_item.unit_type,
             units: (service_item.service_item.units)? service_item.service_item.units : 0,
             units_completed: (service_item.service_item.units_completed) ? service_item.service_item.units_completed :0
             })
        
        );
      //this is super ridiculous

      this.setState(prevState =>({
        ...prevState,
        serviceItemsList: serviceItemsList,
        serviceOrder:{
            ...prevState.serviceOrder,
            supplementary_service_order_lines_attributes: supplementary_service_order_lines
          }
        }
          ));
    }
  }
   handleToastMessage(messageValue){
    
    this.setState({showToast:true, toastMessage:messageValue});
    
    
  }
  onCloseToast(e){

     
    this.setState({showToast:false, toastMessage:'', apiError:false});
  }

  onBackButtonPressed(e)
  {
    if(this.props.previous_page)
    {
      window.location = this.props.previous_page; //go back to where you came from
    }
    else
    {
      window.location = "/service_orders/" ; //go back to list view
    }
  }

  createSupplementaryServiceOrder()
  {
    request = this.state.create_request;
    let data = this.state.serviceOrder;
    request.body = {supplementary_service_order: data};
    fetchData = new FetchData(request);
    let apiError = false;
    this.setState({isFetching:true})
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          // We need to have a success alert here 
          // and change state
         
         this.setState({showErrors: false, isFetching: false});
         apiError = false;
         this.handleToastMessage("Successfully created Service Order");
         
         //taking it to the show screen
         ReactDOM.render(<SupplementaryServiceOrderHigherComponent view ="show" onBackButtonPressed={(e)=>this.onBackButtonPressed(e)} id={response.body.supplementary_service_order.id}/>, document.getElementById('root') );
          //am doing this because the above line of rendering doesnt seem to work sometimes (donno why)
          //window.location = "/service_orders/".concat(response.body.supplementary_service_order.id)
         } else {
          // handle error here
          apiError = true;
          this.setState({isFetching:false, showErrors:false});
          //iterating over the messages
          let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
          
          this.handleToastMessage(apiErrorMsg);

   
         }
       })
       .catch(error => {
         console.log(error);
       });
       this.focus();
  }

  constructBodyForUpdate(data)
  {
    return({supplementary_service_order: {
                          service_provider_id: data.service_provider_id ? data.service_provider_id : '',
                          customer_id: data.customer_id ? data.customer_id : '',
                          provided_service_option_id: data.provided_service_option_id ? data.provided_service_option_id:'' ,
                          executed_facility_id: data.executed_facility_id ? data.executed_facility_id:'',
                          facility_id: data.facility_id ? data.facility_id:'',
                          customer_facility_id: data.customer_facility_id ? data.customer_facility_id:'',
                          supplementary_service_order_lines_attributes: data.supplementary_service_order_lines_attributes,
                          applicable_start_date: data.applicable_start_date ? data.applicable_start_date:'',
                          applicable_end_date: data.applicable_end_date? data.applicable_end_date:'',
                          provided_for_type: data.provided_for_type,
                          provided_for_id: data.provided_for_id ? data.provided_for_id:'',
                          customer_reference: data.customer_reference ? data.customer_reference : '',
                          vendor_reference: data.vendor_reference? data.vendor_reference:'',
                          ref_1: data.ref_1 ? data.ref_1:'',
                          ref_2: data.ref_2 ? data.ref_2:'',
                          ref_3: data.ref_3 ? data.ref_3:'',
                          ref_4 : data.ref_4 ? data.ref_4: '',
                          ref_5: data.ref_5 ? data.ref_5: '',
                          start_date: data.start_date ? data.start_date : '',
                          notes: data.notes,
                          requested_completion_date: data.requested_completion_date? data.requested_completion_date:''}});
  }

  updateSupplementaryServiceOrder()
  {
    request = this.state.update_request;
    let data = this.state.serviceOrder;
    
    request.body = this.constructBodyForUpdate(this.state.serviceOrder);
    fetchData = new FetchData(request);
    let apiError = false;
    this.setState({isFetching:true})
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          // We need to have a success alert here 
          // and change state
         
         this.setState({showErrors: false, isFetching: false});
         apiError = false;
         this.handleToastMessage("Successfully updated Service Order");
         
         //taking it to the show screen
         //ReactDOM.render(<SupplementaryServiceOrderShow onBackButtonPressed={(e)=>this.onBackButtonPressed(e)} id={response.body.supplementary_service_order.id}/>, document.getElementById('root') );
          window.location = "/service_orders/".concat(response.body.supplementary_service_order.id)
         } else {
          // handle error here
          apiError = true;
          this.setState({isFetching:false, showErrors:false});
         
          let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
          this.handleToastMessage(apiErrorMsg);
      
   
         }
       })
       .catch(error => {
         console.log(error);
       });
       this.focus();
      
  }
  
  handleSubmit(event)
  {
      event.preventDefault();
    if(validateForm(this.state.errors)) {
    
       this.setState({showErrors:false});
      //creating the supplementary service order
      if(this.props.view == "create"){

        this.createSupplementaryServiceOrder();
      }
      else if (this.props.view=="edit"){
          this.updateSupplementaryServiceOrder();
      } 
    }else{
      this.setState({showErrors: true});
      this.focus();
    }
  }

  render() {
    var Row = ReactBootstrap.Row;
    var Col = ReactBootstrap.Col;
    var FormControl = ReactBootstrap.FormControl;
    const {errors} = this.state;
    let errorCount = 0;
    Object.keys(errors).map((error,index)  => ( 
         (errors[error]!='')?errorCount++ : null ));
    
    const today = getToday();
     
    let  provided_service_option_disabled = this.props.view=="edit" ? true: false;
    
    let vendor_dropDown_disabled = this.state.serviceOrder && this.props.view == "edit" && !(this.state.serviceOrder.status=="Created") || this.state.vendor_bill_invoice_status === "submitted"? true: false;
    let facility_dropDown_disabled= vendor_dropDown_disabled;
    let units_disabled = vendor_dropDown_disabled;

    let customer_reference_disabled = this.state.serviceOrder && this.props.view == "edit" && !( this.state.serviceOrder.status=="Created" || this.state.serviceOrder.status == "In Progress") ? true : false;
    let vendor_reference_disabled = customer_reference_disabled;
    let ref_1_disabled = customer_reference_disabled;
    let ref_2_disabled = customer_reference_disabled;
    let ref_3_disabled = customer_reference_disabled;
    let requested_completion_date_disabled = customer_reference_disabled;
    let applicable_start_date_disabled = customer_reference_disabled;
    let applicable_end_date_disabled = customer_reference_disabled;
    let customer_facility_dropDown_disabled = vendor_dropDown_disabled;
    
    return (
      
      <div >
      <AuthContext.Consumer>
                    {({login, privileges, company_id, login_details}) => (
      <FetchAndRender requests = {this.state.pss_requests}  onMount= {(resp,hadError) => this.formMount(resp, hadError, company_id)}>
        {({responses, requestHadError}) => (
          <React.Fragment>
            { requestHadError ? ( 
              <div> <h3>{this.props.view == "edit" ? (this.props.onBackButtonPressed?( <PageTitleWithBackButton title={responses.edit_request.error.exception.message} showBackButton={true} onBackButtonPressed={(e)=>this.props.onBackButtonPressed(e)}/> 
             ): ( <PageTitleWithBackButton title={responses.edit_request.error.exception.message} showBackButton={true} onBackButtonPressed={(e)=>this.onBackButtonPressed(e)}/>) )  : responses.pss_request.error.exception.message}</h3></div>
            ) : (
            <div>
            {this.state.showToast ? <SXToast message={this.state.toastMessage} show={this.state.showToast} onCloseToast={(e)=>this.onCloseToast(e)}/> : null}
            {this.props.onBackButtonPressed?( <PageTitleWithBackButton title={this.props.pageTitle} showBackButton={true} onBackButtonPressed={(e)=>this.props.onBackButtonPressed(e)}/> 
             ): ( <PageTitleWithBackButton title={this.props.pageTitle} showBackButton={true} onBackButtonPressed={(e)=>this.onBackButtonPressed(e)}/>)}
             {this.state.showErrors  && errorCount > 0 ? 
              (<ErrorContainer  
              errors={this.state.errors}/>
              ) : null}
              <SXFormHorizontal  horizontalValue = "true"  onSubmit={(event)=>this.handleSubmit(event)}>
              <Row>
                <Col sm={4}>
                  {this.props.view == "edit"? (<SXLabelAndValue label="Service" mandatory={true} value={this.state.serviceOrder.provided_service_option_name} />)
                    : 
                    (<SXSelectGroup chosen={true}  disabled={provided_service_option_disabled} errors={errors.provided_service_option_id} mandatory={true} id="providedServiceOption" defaultVal={this.props.view=="edit"? this.state.serviceOrder.provided_service_option_id: this.state.providedServiceOptionSelectList[0].value} label = "Service: " name="provided_service_option_id" type="select" items={this.state.providedServiceOptionSelectList} onChange ={(e)=> this.handleChangeOfProvidedServiceOption(e, company_id)} />)
                  } 
                </Col>  
                <Col sm={4}>
                 <SXDatePicker showTime={true} errors={errors.requested_completion_date} mandatory={true} disabled={requested_completion_date_disabled} 
                  id="requested_completion_date" name="requested_completion_date" 
                  defaultVal={this.props.view=="edit" && this.state.serviceOrder.requested_completion_date ? (new Date(this.state.serviceOrder.requested_completion_date)) : new Date()} 
                  label={<b>Requested Date: </b>} onChange = {(e) => this.onChangeOfInput(e)} />
                </Col>
              </Row>
 
              {(this.props.provided_for_type && Object.keys(this.state.provided_for_detail_requests).length > 0) ? ( <FetchAndRender requests = {this.state.provided_for_detail_requests} onMount = {(resp, hadError) => this.providedForDetailMount(resp, hadError, company_id)} >
                    {({responses, requestHadError}) => (
                      <React.Fragment>
                      {requestHadError ? (
                        <div> {responses.provided_for_detail_request.error.exception.message}</div>
                      ) : (
                        <React.Fragment>
                        <Row className="mb-2"> 
                          <Col sm = {4}>
                            <SXLabelAndValue label="Requested For" value={this.state.provided_for_summary} link={this.state.provided_for_url} />
                          </Col>
                        </Row>
                        { this.state.is_inter_branch ? (null) : 
                          (
                            <Row >
                              <Col sm ={4}>                              
                                {(this.state.customerList.length == 1) ? (<SXLabelGroup id="customer" label="Customer: " value={(this.state.customerList[0].label) ? (this.state.customerList[0].label || "" ) : ("N/A") } />) :( <SXSelectGroup chosen={true} errors={errors.customer_id} mandatory={true} id="customer_id" defaultVal={this.state.customerList[0].value} label = "Customer: " name="customer_id" type="select" items={this.state.customerList} onChange={(e)=>this.handleChangeOfCustomer(e)}/>)}     
                              </Col>
                              <Col  sm={4}>
                               <SXFieldGroup id="customer_reference"
                                disabled={customer_reference_disabled} 
                                defaultValue={this.state.serviceOrder.customer_reference? this.state.serviceOrder.customer_reference : ''} 
                                label="Customer Reference: " name="customer_reference" type="text"  placeholder="Enter Customer Reference" onChange = {(e) => this.onChangeOfInput(e)} />
                              </Col>
                            </Row>
                          )
                        }
                        
                        </React.Fragment>

                      )}
                      </React.Fragment>
                 )}

                  </FetchAndRender> ) : (
              
                this.props.view=="edit"?
                 (<React.Fragment>
                  {(this.state.provided_for_summary != null) ? (
                    <Row className="mb-2">
                      <Col sm = {4}>
                         <SXLabelAndValue label="Requested For" value={this.state.provided_for_summary} link={this.state.provided_for_url} />
                      </Col>
                    </Row> 
                  ) : (null)}
                  {
                    this.state.is_inter_branch ? (null) :
                    (
                      <Row >
                        <Col sm={4}><SXLabelGroup id="customer" label="Customer: " value={(this.state.serviceOrder.customer_name) ? (this.state.serviceOrder.customer_name || "" ) : ("N/A") } /></Col>
                        <Col  sm={4}>
                        <SXFieldGroup id="customer_reference" disabled={customer_reference_disabled}
                         label="Customer Reference: "
                         name="customer_reference" type="text"
                         defaultValue={this.props.view=="create"? '': this.state.serviceOrder.customer_reference}
                         placeholder="Enter Customer Reference"
                         onChange = {(e) => this.onChangeOfInput(e)} />
                        </Col>
                      </Row>
                    )
                  }
                  </React.Fragment>) :
                 (
                  <AuthContext.Consumer>
                        {({login, privileges, company_id, login_details}) => (
                      Object.keys(this.state.customer_requests).length > 0 ? (
                      <FetchAndRender requests = {this.state.customer_requests} onMount = {(resp, hadError) => this.customerRequestSelectMount(resp, hadError, company_id)} >
                        {({ responses, requestHadError}) => (
                          <React.Fragment>
                            { requestHadError ? (
                             <div> {responses.customer_request.error.exception.message} </div>
                            ) : (
                              <Row >
                              <Col  sm={4}>  
                              {(!this.state.provided_to_customer && this.state.customerList.length == 1 && company_id == this.state.customerList[0].value) ? (<SXLabelGroup id="customer" label="Customer: " value={(this.state.customerList[0].label) ? (this.state.customerList[0].label || "" ) : ("N/A") } />) :( <SXSelectGroup chosen={true} errors={errors.customer_id} mandatory={true} id="customer_id" defaultVal={this.state.customerList[0].value} label = "Customer: " name="customer_id" type="select" items={this.state.customerList} onChange={(e)=>this.handleChangeOfCustomer(e)}/>)}
                              </Col> 
                              <Col  sm={4}>
                                <SXFieldGroup id="customer_reference" label="Customer Reference: " name="customer_reference" type="text"  placeholder="Enter Customer Reference" onChange = {(e) => this.onChangeOfInput(e)} />
                              </Col></Row>
                            ) }
                          </React.Fragment>
                        )}
                      </FetchAndRender>
                     ) : ( null))}
                  </AuthContext.Consumer>  
                 ))
                 }
                {
                  <AuthContext.Consumer>
                    {({login, privileges, company_id, login_details}) => (
                      this.state.provided_by_vendor && !this.state.is_inter_branch ?(
                      Object.keys(this.state.vendor_requests).length > 0  && !login_details.is_customer_login ? (
                      <FetchAndRender requests = {this.state.vendor_requests} onMount = {(resp, hadError) => this.vendorRequestSelectMount(resp, hadError)} >
                        {({ responses, requestHadError}) => (
                           <React.Fragment>
                          { requestHadError ? (
                            <div> {responses.vendor_request.error.exception.message}</div>
                          ) : (
                          <Row >
                           <Col  sm={4}>
                              <SXSelectGroup chosen={true} id="service_provider_id" disabled={vendor_dropDown_disabled || login_details.is_customer_login}
                                defaultVal={this.props.view=="edit"? this.state.service_provider_id : this.state.vendorList[0].value} label = "Vendor: " name="service_provider_id" type="select" items={this.state.vendorList} onChange={(e)=> this.handleChangeOfVendor(e)} />
                           </Col>
                           <Col sm={4}>
                              {this.state.provided_by_vendor && !this.state.is_inter_branch ? (<SXFieldGroup 
                                disabled={vendor_reference_disabled}
                                defaultValue={this.props.view=="edit"? this.state.serviceOrder.vendor_reference : ''}
                                id="vendor_reference" label="Vendor Reference: " name="vendor_reference" type="text"  placeholder="Enter Vendor Reference" onChange = {(e) => this.onChangeOfInput(e)} />) : (null)}
                          </Col>
                           
                          </Row>
                          ) }
                        </React.Fragment>
                      )}
                      </FetchAndRender>
                      ) : (<VendorTextComponent view = {this.props.view} 
                              vendor_reference_disabled = {vendor_reference_disabled}
                              provided_by_vendor = {this.state.provided_by_vendor}
                              serviceOrder = {this.state.serviceOrder}
                              onChangeOfInput = {(e)=> this.onChangeOfInput(e)}/>)
                      ) :null)}
                    </AuthContext.Consumer>
                  }
                   
                 {
                    Object.keys(this.state.facilities_requests).length > 0 ? (
                    <FetchAndRender requests = {this.state.facilities_requests} onMount = {(resp, hadError) => this.facilityRequestSelectMount(resp, hadError)} >
                    {({ responses, requestHadError}) => (
                     <React.Fragment>
                     { requestHadError ? (
                        <div> {responses.facility_request.error.exception.message}</div>
                        ) : (
                          
                        <Row >
                         <Col sm={4}>
                          <SXSelectGroup 
                            disabled={facility_dropDown_disabled} 
                            chosen={true}
                            errors={errors.executed_facility_id}
                            mandatory={true} id="executed_facility_id" 
                            defaultVal={this.props.view=="edit"? this.state.executed_facility_id : this.state.default_facility_id}
                            label = "Facility: " 
                            name="executed_facility_id"
                            type="select" 
                            items={this.state.executedFacilitiesList} 
                            onChange={(e)=> this.handleChangeOfExecutedFacility(e)} />
                          </Col>
                          </Row>
                        
                       ) }
                      </React.Fragment>
                       )}
                      </FetchAndRender>
                      ) : (null)

                  }
                  {

                    Object.keys(this.state.customer_facilities_requests).length > 0 && (this.state.provided_to_customer || this.state.is_inter_branch ) ? (
                    <FetchAndRender requests = {this.state.customer_facilities_requests} onMount = {(resp, hadError) => this.customerFacilityRequestSelectMount(resp, hadError)} >
                    {({ responses, requestHadError}) => (
                     <React.Fragment>
                     { requestHadError ? (
                        <div> {responses.customer_facility_request.error.exception.message}</div>
                        ) : (
                          
                        <Row >
                         <Col sm={4}>

                          <SXSelectGroup 
                            disabled={customer_facility_dropDown_disabled} 
                            chosen={true}
                            errors={errors.customer_facility_id}
                            mandatory={this.state.is_inter_branch == true} id="customer_facility_id" 
                            defaultVal={ this.props.view == "edit" ? this.state.customer_facility_id : ''}
                            label = "Customer Facility: " 
                            name="customer_facility_id"
                            type="select" 
                            items={this.state.customerFacilitiesList} 
                            onChange={(e)=> this.handleChangeOfCustomerFacility(e)} />
                          </Col>
                          { this.state.is_inter_branch ? 
                            (
                              <Col  sm={4}>
                                <SXFieldGroup id="customer_reference" disabled={customer_reference_disabled}
                                  label="Reference: "
                                  name="customer_reference" type="text"
                                  defaultValue={this.props.view=="create" ? '': this.state.serviceOrder.customer_reference}
                                  placeholder="Enter Reference"
                                  onChange = {(e) => this.onChangeOfInput(e)} />
                              </Col>
                            ) : null 
                          }
                        </Row>
                        
                       ) }
                      </React.Fragment>
                       )}
                      </FetchAndRender>
                      ) : (null)

                  }

                
                  {(this.state.applicable_date_mandatory == true &&( this.props.service_category_name == "Generic Supplementary" || this.props.service_category_name == "Vehicle Supplementary" )) ? (
                    <Row >
                      <Col sm={4}>
                      
                      <SXDatePicker id="applicable_start_date"
                      showTime={true}
                      noDefault={this.props.view=="edit" && this.state.serviceOrder.applicable_start_date ? false : true}
                      disabled={applicable_start_date_disabled}
                      name="applicable_start_date"  label={<b> Effective Start Date:</b>}
                      mandatory={this.state.applicable_date_mandatory}
                      onChange = {(e) => this.onChangeOfInput(e)}
                      errors={errors.applicable_start_date}
                      defaultVal={this.props.view=="edit" && this.state.serviceOrder.applicable_start_date ? (new Date(this.state.serviceOrder.applicable_start_date)) : null} />
          
                      </Col>
                      <Col sm={4}>
                        <SXDatePicker id="applicable_end_date"
                        showTime={true}
                        noDefault = {this.props.view=="edit" && this.state.serviceOrder.applicable_end_date ? false : true}
                        disabled={applicable_end_date_disabled}
                        mandatory={this.state.applicable_date_mandatory}
                        errors={errors.applicable_end_date}
                        name="applicable_end_date" label={<b>Effective End Date: </b>} 
                        onChange = {(e) => this.onChangeOfInput(e)}
                        defaultVal={this.props.view=="edit" && this.state.serviceOrder.applicable_end_date ? (new Date(this.state.serviceOrder.applicable_end_date)) : null} />
                      </Col>
                    </Row>
                  ) : ( null ) }


                  <Row >
                    {((this.state.label_for_ref_1 && this.state.label_for_ref_1.trim()) || this.state.serviceOrder.ref_1) ? (
                    <Col sm="4">
                      <SXFieldGroup id="ref_1" 
                      disabled={ref_1_disabled} label={((this.state.label_for_ref_1) ? (this.state.label_for_ref_1.trim() || "Ref #1") : "Ref #1") +": "}  name="ref_1" type="text"  placeholder={"Enter " + this.state.label_for_ref_1} defaultValue={this.props.view == "edit"? this.state.serviceOrder.ref_1: ''} onChange = {(e) => this.onChangeOfInput(e)} />
                    </Col> ) : ( null ) }
                    {((this.state.label_for_ref_2 && this.state.label_for_ref_2.trim()) || this.state.serviceOrder.ref_2) ? (
                    <Col sm="4">
                      <SXFieldGroup id="ref_2" 
                      disabled={ref_2_disabled} label={((this.state.label_for_ref_2) ? (this.state.label_for_ref_2.trim() || "Ref #2") : "Ref #2") +": "}  name="ref_2" type="text"  placeholder={"Enter " + this.state.label_for_ref_2} defaultValue={this.props.view == "edit"? this.state.serviceOrder.ref_2: ''}
                      onChange = {(e) => this.onChangeOfInput(e)} />
                    </Col> ) : ( null ) }
                    {((this.state.label_for_ref_3 && this.state.label_for_ref_3.trim() ) || this.state.serviceOrder.ref_3) ? (
                    <Col sm="4">
                      <SXFieldGroup id="ref_3" 
                      disabled={ref_3_disabled} label={((this.state.label_for_ref_3) ? (this.state.label_for_ref_3.trim() || "Ref #3") : "Ref #3") +": "} name="ref_3" type="text"  placeholder={"Enter " + this.state.label_for_ref_3} onChange = {(e) => this.onChangeOfInput(e)}
                      defaultValue={this.props.view == "edit"? this.state.serviceOrder.ref_3: ''} />
                    </Col>  ) : ( null ) }
                  </Row>
                  <Row>
                    {((this.state.label_for_ref_4 && this.state.label_for_ref_4.trim()) || this.state.serviceOrder.ref_4) ? (
                    <Col sm="4"> <SXFieldGroup id="ref_4" 
                      disabled={ref_3_disabled} 
                      label={((this.state.label_for_ref_4) ? (this.state.label_for_ref_4.trim() || "Ref #4") : "Ref #4") +": "} 
                      name="ref_4" type="text" 
                      placeholder= {"Enter "+ this.state.label_for_ref_4}
                      onChange = {(e) => this.onChangeOfInput(e)}
                      defaultValue={this.props.view == "edit"? this.state.serviceOrder.ref_4: ''} /> </Col> ) : ( null ) }
                    {((this.state.label_for_ref_5 && this.state.label_for_ref_5.trim()) || this.state.serviceOrder.ref_5) ? (
                      <Col sm="4"> <SXFieldGroup id="ref_5" 
                      disabled={ref_3_disabled} 
                      label={((this.state.label_for_ref_5) ? (this.state.label_for_ref_5.trim() || "Ref #5") : "Ref #5") +": "} 
                      name="ref_5" type="text" 
                      placeholder={"Enter " + this.state.label_for_ref_4}
                      onChange = {(e) => this.onChangeOfInput(e)}
                      defaultValue={this.props.view == "edit"? this.state.serviceOrder.ref_5: ''} /> </Col> ) : ( null ) }

                  </Row>
                  <Row >
                 
                  <Col sm="12">
                    <span><b>Notes: </b></span><FormControl as={"textarea"} rows="3" name={"notes"} defaultValue={this.props.view == "edit"? this.state.serviceOrder.notes :''} onChange = {(e) => this.onChangeOfInput(e)}/>
                    
                  </Col></Row>
                  <br/>
                   <Row > <Col sm="12">
                  {
                    this.props.view=="create"? (
                    Object.keys(this.state.service_items_requests).length > 0 ? (
                    <FetchAndRender requests = {this.state.service_items_requests} onMount = {(resp, hadError) => this.serviceItemsRequestMount(resp, hadError)} >
                    {({ responses, requestHadError}) => (
                     <React.Fragment>
                     { requestHadError ? (
                        <div> {responses.service_item_request.error.exception.message}</div>
                        ) : (
                        <div >
                         {this.state.serviceItemsList.length > 0 ? <ServiceItemTable 
                          items={this.state.serviceItemsList} 
                          errors = {errors.units}
                          onChange={(e, selectedRow, index)=>this.onChangeOfServiceItems(e, selectedRow, index)} 
                          tableVars={this.state.serviceItemsTableVars}/>
                         : null} 
                        </div>
                       ) }
                       
                       
                      </React.Fragment>
                       )}
                      </FetchAndRender>
                        ) : (null) )
                       :
                      ( this.state.serviceItemsList.length > 0 ?  (<ServiceItemTable 
                          items={this.state.serviceItemsList} 
                          disabled={units_disabled}
                          errors = {errors.units}
                          onChange={(e, selectedRow, index)=>this.onChangeOfServiceItems(e, selectedRow, index)} 
                          tableVars={this.state.serviceItemsTableVars}/>): null)

                  }</Col></Row>
                     
             </SXFormHorizontal>
             </div>
           )}
         </React.Fragment>
       )}
      </FetchAndRender>  )}</AuthContext.Consumer> 
      
      </div>
    );
  }
}

const VendorTextComponent = (props)=> {
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;
  
  return(
          <Row >
            <Col  sm={4}>
              <SXLabelAndValue label="Vendor" value={props.serviceOrder.service_provider_name ? props.serviceOrder.service_provider_name : " "}  />
            </Col>
            <Col sm={4}>
              {props.provided_by_vendor? (<SXFieldGroup 
                disabled={props.vendor_reference_disabled}
                defaultValue={props.view=="edit"? props.serviceOrder.vendor_reference : ''}
                id="vendor_reference" label="Vendor Reference: " name="vendor_reference" type="text"  placeholder="Enter Vendor Reference" 
                onChange = {(e) => props.onChangeOfInput(e)} />
                ) : (null)
              }
            </Col>
                           
          </Row>
    );
}

SupplementaryServiceOrderForm.defaultProps = {
 service_category_name: "Generic Supplementary",
 pageTitle: "Create Service Order ",
 view: "create",
 }


  
  



                      
