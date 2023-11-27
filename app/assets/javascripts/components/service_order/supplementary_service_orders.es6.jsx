class SupplementaryServiceOrder extends React.Component{
	constructor(props){
		super(props);
    this.state = {
        page: 1,
    		requests: {list_request: {url: "/uiapi/supplementary_service_orders/get_service_orders?page=".concat(1)}  },
        count: 0,
        view: "list",
    		showToast:false,
    		toastMessage: ' ',
        title: 'Service Orders',
    		serviceOrderListTableVars: [{table_header: "Ref", api_field:"number", link: true}, 
                        {table_header: "Service", api_field:"service"},
                        {table_header: "Status", api_field: "status"},
                        {table_header: "Date", api_field: "date"},
                        {table_header: "Customer / Vendor", api_field: "customer_vendor_name"},
                        {table_header: "Reference", api_field: "reference"},
                        {table_header: "Actions"}
                       ],
                      service_category_name: "Generic Supplementary",
                      items:[],
                      
                      showAlert:false,
                      toastMessage:'',
                      event:{
                        occurred_at: getToday(),
                        description:'',
                        cancelation_reason:''
                      },
                      searchButtonPressed:false

	    }
      this.fetchCancelationReasonCodesAPI = debounce(this.fetchCancelationReasonCodesAPI, 200);
      this.focus = this.focus.bind(this);
      setRoute("/service_orders");
	}

  focus(){
    window.scrollTo(0, 0);
  }

  onToastMessageChange(message){
    this.setState({toastMessage: message, showToast: true})
  }

  onCloseToast(e){
   
    this.setState({showToast:false, toastMessage:'', view:"list"});
  }

	onAddServiceOrderButtonClick(e) {
    	e.preventDefault();
    	this.setState({view: "create"});
  	}

	onActionButtonClick(serviceOrder, action){
    	event.preventDefault();
      if (action == "print_so")
      {
        this.printServiceOrder(serviceOrder.id);        
      }
      else{
      	this.setState(
          	{
             	view: action,
              selectedServiceOrder: serviceOrder,
             	showAlert: true
        	 }
     		 );
    		}
    }

  onShowClicked(selectedRow)
  {
  			event.preventDefault();
  			this.setState({
  				view: "show",
  				selectedServiceOrder: selectedRow
  			});
  }
  onChangeOfInput(e)
  {
    
    let name = e.target.name;
    let value = e.target.value;
    this.setState(prevState=>({
     ...prevState,
      event:{
        ...prevState.event,
        [name] : value
      }
    }));
  }

  search(e, searchText) {
  	e.preventDefault();
    url = "/uiapi/supplementary_service_orders/search?q=" + encodeURI(searchText);
    this.setState(prevState=>({
                          ...prevState,
                          requests: {list_request : { url: url } }, 
                          title: 'Search Results',
                          searchButtonPressed: true }));
    
  }
  backButtonPressedFromSearchView(e)
  {
    url = "/uiapi/supplementary_service_orders/get_service_orders?page=".concat(this.state.page);
    this.setState(prevState=>({
                          ...prevState,
                          requests: {list_request : { url: url } }, 
                          count: 0,
                          title: 'Service Orders',
                          searchButtonPressed: false }));
  }
  printServiceOrder(id)
  {
    const printUrl = "/service_orders/".concat(id).concat("/print") ; //just this for now
    window.open(printUrl, "_blank");
  }

  onBackButtonPressed(e){
    
    this.setState({
      view: "list",
      showAlert: false
    });
    setRoute("/service_orders");
   
  }

  onSuccessfulCreationOfServiceOrder(data){
    //actually have to take it to the show screen of the service order
    this.setState({view: "show", selectedServiceOrder: data});
  }

  onSuccessfulUpdationOfServiceOrder(){
    this.setState({view: 'show'})
  }

  onAlertDismiss(e)
  {
    this.setState({showAlert: false, view:"list"});
  }

  successfulCancelationOfService(status, events)
  {
    this.onToastMessageChange("Successfully canceled service order ");   
    this.setState({showAlert: false, view:"list"});
    this.focus();
    
  }
  unsuccessfulCancelationOfService(error)
  {
    this.onToastMessageChange(error);
    this.setState({ showAlert: false, view:"list"});
    this.focus();
  }
  successfulRecordingOfEvent(events)
  {
    this.onToastMessageChange("Successfully recorded event ");   
    this.setState({showAlert: false});
    this.focus();
  }

  unsuccessfulRecordingOfEvent(error)
  {
    this.onToastMessageChange(error);
    this.setState({ showAlert: false});
    this.focus();
  }

  successfulChangeHoldStatus(service_order)
  {
    this.onToastMessageChange("Successfully changed hold status ");   
    // 1. Make a shallow copy of the items
    let items = [...this.state.items];
    let index = items.findIndex(x => x.service_order.id ===service_order.id);
    if(index !== -1)
    {
      let item = {...items[index]};
      let obj = item.service_order.actionButtonList.find(x => x.key === 'hold_status_lock');
      let indexOfLockHoldButton = item.service_order.actionButtonList.indexOf(obj);
      item.service_order.actionButtonList.fill(obj.show = service_order.show_hold_link, indexOfLockHoldButton, indexOfLockHoldButton++);
      
      let obj1 = item.service_order.actionButtonList.find(x => x.key === 'hold_status_unlock');
      let indexOfUnlockHoldButton = item.service_order.actionButtonList.indexOf(obj1);
      item.service_order.actionButtonList.fill(obj1.show = service_order.show_unlock_hold_link, indexOfUnlockHoldButton, indexOfUnlockHoldButton++);

      item.service_order.holds_present = service_order.show_unlock_hold_link;
      item.service_order.holds_title = service_order.holds_title
      items[index] = item;
      this.setState({
      items: items
    });
      
    }
    this.setState({showAlert: false});
    this.focus();
  }

  unsuccessfulChangeHoldStatus(error)
  {
    this.onToastMessageChange(error);
    this.setState({ showAlert: false});
    this.focus();
  }
 
  handlePageClick(page_number)
  {
    this.setState({page: page_number})
    this.setState({requests: {list_request: {url: "/uiapi/supplementary_service_orders/get_service_orders?page=".concat(page_number)} }, searchButtonPressed:false})
  }
  listMount(resp, hadError, login_details)
  {
    if(!hadError){
           
      let itemsList=[];
      let STATUS_COMPLETED = "Completed";
      let STATUS_CANCELED = "Canceled";
      let STATUS_CREATED = "Created";
      resp.list_request.response.service_orders.map((item, index)=> {

        let actionButtonList = [ {key: 'record_event', action: "record_general_event", title: "Record Event", className:"fa fa-comment", show: true},
                                 {key: 'print', action: "print_so", title: "Print Service Order", className:"fa fa-print", show: true, privileges:["view_supplementary_service_orders", "manage_supplementary_service_orders"]},      
                                ];
       
        if( item.service_order.status == STATUS_CREATED && (login_details.is_shipx_customer_login || (login_details.is_vendor_login && item.service_order.can_vendor_edit_service_order == true) || (login_details.is_customer_login && item.service_order.can_customer_edit_service_order == true )))
        {
          actionButtonList.push({key:'cancel', action: "cancel", title: "Cancel Service", className:"fa fa-times", show: true, privileges:["cancel_supplementary_service_orders"]});
        }
        else{
          actionButtonList.push({key:'cancel', action: "cancel", title: "Cancel Service", className:"fa fa-times", show: false, privileges:["cancel_supplementary_service_orders"]});
        }
        if(item.service_order.status == STATUS_CANCELED || item.service_order.status == STATUS_COMPLETED || (login_details.is_vendor_login && (item.service_order.can_vendor_edit_service_order == false)) || (login_details.is_customer_login && (item.service_order.can_customer_edit_service_order == false )))
        {
          actionButtonList.push({key: 'edit', action:"edit", title:"Edit Service Order", className:"fa fa-edit", show: false, privileges:["manage_supplementary_service_orders"]})
        }
        else{
          actionButtonList.push({key: 'edit', action:"edit", title:"Edit Service Order", className:"fa fa-edit", show: true, privileges:["manage_supplementary_service_orders"]})
        }
        actionButtonList.push({key: "hold_status_lock", action: 'add_hold', title: "Add Hold", className: "fa fa-lock" , show: item.service_order.show_hold_link, privileges:["can_add_sso_on_hold"]})
        actionButtonList.push({key: "hold_status_unlock", action: 'remove_hold', title: "Remove Hold", className: "fa fa-unlock" , show: item.service_order.show_unlock_hold_link , privileges:["can_remove_sso_from_hold"]})
        
        customer_vendor_name = (item.service_order.customer_name) ? (item.service_order.customer_name) : (item.service_order.service_provider_name)
        // If showing customer name, show customer reference
        reference = (item.service_order.customer_name) ? (item.service_order.customer_reference) : (item.service_order.vendor_reference)
       
        this.fetchCancelationReasonCodesAPI();
        itemsList.push(
          {
            service_order:{
              id: item.service_order.id,
              number: item.service_order.number,
              service: item.service_order.service,
              service_category_name: item.service_order.service_category_name,
              status:item.service_order.status,
              date:item.service_order.date,
              customer_vendor_name: customer_vendor_name,
              reference: reference,
              provided_service_option_id: item.service_order.provided_service_option_id,
              holds_present: item.service_order.holds_present,
              holds_title: item.service_order.holds_title,
              actionButtonList: actionButtonList
            }
          });
      

      });

      this.setState(prevState=>({
                          ...prevState,
                          items: itemsList,
                          count: resp.list_request.response.count 
                    }));
  
      this.focus();
    }
  }
  fetchCancelationReasonCodesAPI()
  {
    if(!this.state.cancelation_reason_codes)
    {
      let request = {url:"/uiapi/supplementary_service_orders/get_cancelation_reason_codes/"};
      fetchData = new FetchData(request);
      this.setState({isFetching:true});
      fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
                                
          this.setState(prevState=> ({
            ...prevState,
            cancelation_reason_codes : response.body.cancelation_reason_codes,
            isFetching:false

           }));
          
         } else {
         //handle error here
        
          let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
          this.showToastMessage(apiErrorMsg);
 
         }
       })
       .catch(error => {
        console.log("Error while fetching cancelation reason codes " +error);
        this.setState({isFetching:false});
         
       });
    }
   

  }

	render(){
	
  const today = getToday();
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;

  return (
      	
        <IfAuthorized privileges={["manage_supplementary_service_orders", "view_supplementary_service_orders"]} displayForNotAuthorized={DisplayForNotAuthorizedFullWidth}>
          <React.Fragment>
          {this.state.showToast == true? <SXToast message={this.state.toastMessage} show={this.state.showToast} onCloseToast={(e)=>this.onCloseToast(e)}/> :null}
          {this.state.view == "list" || this.state.view == "record_general_event" || this.state.view=="cancel" || this.state.view=="add_hold" ||this.state.view=="remove_hold"? 
          (
          	<div> 
            	<PageTitle title={this.state.title} />
              <Row>
                <Col>
                <IfAuthorized privileges="manage_supplementary_service_orders" displayForNotAuthorized={DisplayForNotAuthorizedNull}>
                  <AddItemButton buttonTitle={"Create Service Order"} onClick = {(e) => this.onAddServiceOrderButtonClick(e)} />
                </IfAuthorized>
                </Col>
                <Col>
                  <SXSearch searched={this.state.searchButtonPressed} onBackButtonPressed= {(e)=>this.backButtonPressedFromSearchView(e)} search = {(e, searchText) => this.search(e, searchText)} />
                </Col>
              </Row>
              {
                <AuthContext.Consumer>
                  {({login, privileges, company_id, login_details}) => (
                    Object.keys(this.state.requests).length > 0 ? (
                      <FetchAndRender requests={this.state.requests} onMount={(resp,hadError) => this.listMount(resp, hadError, login_details)} >
                        {({responses, requestHadError}) => (
                        <React.Fragment>
                          {requestHadError ? (                      
                              <div> 
                              { responses.list_request.error.exception.message}</div> 
                          ) : (      
                           <div>
                            <SSOListView                           
                              onShowClicked={(selectedRow)=>this.onShowClicked(selectedRow)}  
                              items={this.state.items} 
                              tableVars={this.state.serviceOrderListTableVars}
                              searchView={this.state.searchButtonPressed}
                              onActionButtonClick={(serviceOrder, action)=> this.onActionButtonClick(serviceOrder, action)}/>
                          </div>
                          )}
                        </React.Fragment>
                        )}
                      </FetchAndRender> ) : (<h3>Loading....</h3>)
                  )}
                </AuthContext.Consumer>
              }
              {
                this.state.searchButtonPressed == false && this.state.count > 0 ? 
                ( 
                  <PageNumbers  item_count={this.state.count} 
                                current_page = {this.state.page}
                                handlePageClick={(page_number)=> this.handlePageClick(page_number)}/>
                ) :( null )
              } 
            </div>
          	): null
          }
          {this.state.view == "create" ? (<SupplementaryServiceOrderForm  view={"create"} pageTitle={"Create Service Order"} onBackButtonPressed={(e)=>this.onBackButtonPressed(e)}/>):null}
          {this.state.view =="show" ?(<SupplementaryServiceOrderShow id = {this.state.selectedServiceOrder.id}  onBackButtonPressed={(e)=>this.onBackButtonPressed(e)}   />): null}
          {this.state.view == 'edit'? (<SupplementaryServiceOrderForm  id ={this.state.selectedServiceOrder.id} view={"edit"} pageTitle={"Edit Service Order: "+this.state.selectedServiceOrder.number} service_category_name={this.state.selectedServiceOrder.service_category_name} onBackButtonPressed={(e)=>this.onBackButtonPressed(e)} />):null}
          {
          this.state.view == "cancel"  ?
           ( <SupplementaryServiceOrderCancelForm id ={this.state.selectedServiceOrder.id}
              reasons_list={this.state.cancelation_reason_codes}
              handleDismiss={(e)=> this.onAlertDismiss(e)}
              successfulCancelationOfService={(status, events)=>this.successfulCancelationOfService(status, events)}
              unsuccessfulCancelationOfService={(error)=>this.unsuccessfulCancelationOfService(error)}
              />):  (null)
          }
          {this.state.view == 'record_general_event' ? (<SXRecordEventForm 
                                                        id={this.state.selectedServiceOrder.id}
                                                        controller_name={"supplementary_service_orders"}
                                                        method_name = {"get_facility"}
                                                        handleDismiss={(e)=>this.onAlertDismiss(e)}
                                                        unsuccessfulRecordingOfEvent={(error)=>this.unsuccessfulRecordingOfEvent(error)}
                                                        successfulRecordingOfEvent={(events)=>this.successfulRecordingOfEvent(events)}/>)

            :(null)
          }
          {this.state.view == 'add_hold' ? (<SXChangeHoldStatusForm id={this.state.selectedServiceOrder.id}
                                      controller_name={"supplementary_service_orders"}
                                      title = {"Add " + this.state.selectedServiceOrder.number + " on Hold"}
                                      method_name = {"edit_hold_status"}
                                      unlock = {false}
                                      parent_type = {"SupplementaryServiceOrder"}
                                      type = {"SupplementaryServiceOrder"}
                                      handleDismiss={(e)=> this.onAlertDismiss(e)}
                                      successfulChangeHoldStatus={(service_order)=>this.successfulChangeHoldStatus(service_order)}
                                      unsuccessfulChangeHoldStatus={(error)=>this.unsuccessfulChangeHoldStatus(error)}/>)

            :(null)
          }
          {this.state.view == 'remove_hold' ? 
            (

              <SXChangeHoldStatusForm id={this.state.selectedServiceOrder.id}
                                      controller_name={"supplementary_service_orders"}
                                      title = {"Remove "+ this.state.selectedServiceOrder.number + " from Hold"}
                                      method_name = {"edit_hold_status"}
                                      unlock = {true}
                                      parent_type = {"SupplementaryServiceOrder"}
                                      type = {"SupplementaryServiceOrder"}
                                      handleDismiss={(e)=> this.onAlertDismiss(e)}
                                      successfulChangeHoldStatus={(service_order)=>this.successfulChangeHoldStatus(service_order)}
                                      unsuccessfulChangeHoldStatus={(error)=>this.unsuccessfulChangeHoldStatus(error)}/>
            )

            :(null)
          }
          </React.Fragment>
        </IfAuthorized> 
      
    );
	}
}
class PageNumbers extends React.Component{

  constructor(props){
    super(props);
    
    this.state = {
      item_count: this.props.item_count,
      itemsPerPage: 30,
      current_page: this.props.current_page
    }
  }
  handleClick(e,num) {
    e.preventDefault();
    this.props.handlePageClick(num);
      this.setState({
         current_page: num
      });

  }
  

  render() {
    const { item_count, current_page, itemsPerPage } = this.state;
   
    const pageNumbers = [];
    for (let i = 1; i <= Math.ceil(item_count / itemsPerPage); i++) {
      pageNumbers.push(i);
    }
    
    const renderPageNumbers = pageNumbers.map(number => {
      return (
        <li
          key={number}
          id={number}
          onClick={(e)=>this.handleClick(e,number)}
        >
          {current_page == number ? <b>{number}</b> : number}
        </li>
      );
    });

    return (
      <div>
        <ul id="page-numbers">
          {renderPageNumbers}
        </ul>
      </div>
    );
  }
}

