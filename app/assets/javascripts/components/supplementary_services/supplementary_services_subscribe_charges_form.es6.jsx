class SupplementaryServicesSubscribedChargesForm extends React.Component{
	constructor(props)
	{
		super(props);
		this.state = {
			requests : {service_charges_request:{url:"/uiapi/subscribed_charges?service=".concat(this.props.selected_service_id).concat("&service_type=provided_supplementary_service")}},
			subscribe_request:  {url: "/uiapi/subscribed_charges?service=".concat(this.props.selected_service_id).concat("&service_type=provided_supplementary_service"), method:"POST" , body: null, id: "supplementary_service_charges_subscribe_request"},
      view: 'list',
			showToast: false,
			toastMessage:'',
      subscribed_charges:[],
      unsubscribed_charges:[],
      deleted_charge_id:'',
      showConfirmationDialog: false
		}
    setRoute("/supplementary_services/subscribed_charges?service=".concat(this.props.selected_service_id).concat("&service_type=provided_supplementary_service"));
    this.focus = this.focus.bind(this);
	}
	handleToastMessage(messageValue){
	 	this.setState({showToast:true, toastMessage:messageValue});
  }
 	onCloseToast(e){
   	this.setState({showToast:false, toastMessage:''});
 	}
  onGetSubscribedAndUnsubscribedChargesMount(resp, requestHadError)
  {
    if(!requestHadError)
    {
      let unsubscribed_charges_list = [];
      resp.service_charges_request.response.unsubscribed_charges.map((charge)=>{
          unsubscribed_charges_list.push({charge:charge, subscribed: false})
      });
      this.setState({subscribed_charges: resp.service_charges_request.response.subscribed_charges,
                     unsubscribed_charges: unsubscribed_charges_list});
    }
  }
  onBackButtonPressed(e){
    e.preventDefault();
    window.location = "/supplementary_services/manage?company_id=".concat(this.props.company_id);
  }
  focus(){
    window.scrollTo(0, 0);
  }
  onAlertDismiss(e){
    e.preventDefault();
    this.setState({showConfirmationDialog: false, view: 'list'});
  }
  subscribeChargeTypes(e)
  {
    e.preventDefault();
    let toBeSubscribedChargeList=[];
    this.state.unsubscribed_charges.filter(item => (item.subscribed === true)).map((charge)=>toBeSubscribedChargeList.push(charge.charge[0]));
    request = this.state.subscribe_request;
    request.body = {charges: toBeSubscribedChargeList};
    fetchData = new FetchData(request);
    let apiError = false;
    this.setState({isFetching:true, view: 'create'})
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          // We need to have a success alert here 
          // and change state
         
         this.setState({isFetching: false, view: 'list'});
         this.handleToastMessage("Successfully subscribed to charges");
                  
         } else {
          // handle error here
          this.setState({isFetching:false, view: 'list'});
          //iterating over the messages
          let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
          this.handleToastMessage(apiErrorMsg);

         }
       })
       .catch(error => {
         this.setState({isFetching:false, view: 'list'})
         console.log(error);
       });
       this.focus();
  
  }
  onShowConfirmationForDelete(id)
  {
    this.setState({showConfirmationDialog: true, deleted_charge_id:id});
  }
  deleteChargeType(e)
  {
    e.preventDefault();
    let id = this.state.deleted_charge_id;
    let delete_charges_request = {url:"/uiapi/subscribed_charges/".concat(id).concat("?service=").concat(this.props.selected_service_id).concat("&service_type=provided_supplementary_service"), method: "DELETE", body: null, id: "delete_charge_type_for_supp_service_request"}
    request = delete_charges_request;
    fetchData = new FetchData(request);
    this.setState({isFetching:true, view: 'delete'})
      fetchData.execute()
       .then(response => {
          return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
        })
        .then(response => {
    
          if(response.ok) {
                  
            this.setState({isFetching: false, view: 'list', showConfirmationDialog:false});
            this.handleToastMessage("Successfully unsubscribed charge from "+this.props.selected_service_name+" service");
              
          } else {
              this.setState({showConfirmationDialog:false, view: 'list', isFetching:false, isRecomputingCharges: false})
              let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
              this.handleToastMessage(apiErrorMsg);
          }
         })
        .catch(error => {
      
          console.log(error);
          this.setState({view:'list', showConfirmationDialog:false, isFetching:false});
             
     });
    this.focus();
  }
  handleAvailableChargeTypeChange(e, id)
  {
    let value = e.target.checked;
    let unsubscribed_charges_list = this.state.unsubscribed_charges;
    let charge = unsubscribed_charges_list.find((item) => {return item["charge"][1].id == id});
    charge.subscribed = value;
    this.setState(prevState=>
    ({
      ...prevState,
      unsubscribed_charges: unsubscribed_charges_list
    }));
  }
	
  render(){
    var Spinner = ReactBootstrap.Spinner;
		return(
				<React.Fragment>
        		{
        			this.state.view == 'list' ? (
          			<FetchAndRender requests={this.state.requests} onMount={(resp, requestHadError)=>this.onGetSubscribedAndUnsubscribedChargesMount(resp, requestHadError)}>
            			{({responses, requestHadError}) => (
              				<React.Fragment>
                			{	requestHadError ? (
                 				 <div> 
                 				 	<p>{responses.service_charges_request.error.exception.message}</p>
                 				 </div> 
                				) : 
                				(
                 					<div>
                 					{(this.state.showToast) ? (<SXToast message={this.state.toastMessage} show={this.state.showToast} onCloseToast={(e)=>this.onCloseToast(e)}/>): null}
                 						<ServiceChargesInfo selected_service_name={this.props.selected_service_name} onBackButtonPressed={(e)=>this.onBackButtonPressed(e)}/>
                 						<br/><div>
                              <h5>Subscribed Charge Types</h5>
                              {this.state.subscribed_charges.length > 0? 
                                (
                                  <SubscribedChargeTypeForm subscribed_charges_list = {this.state.subscribed_charges} onDeleteCharge={(id)=>this.onShowConfirmationForDelete(id)}/>
                                ) : <p>No charge type has been subscribed to currently for this service.</p>}
                            </div><br/>
                            <div>  
                 						 <h5>Available Charge Types</h5>
                             {this.state.unsubscribed_charges.length > 0 ? 
                              (
                                <SXFormHorizontal horizontalValue = "true" submitName={"Subscribe"} onSubmit = {(e) => this.subscribeChargeTypes(e)} >
                                  <AvailableChargeTypeFormGroup unsubscribedChargesList={this.state.unsubscribed_charges} onChange = {(e, id) => this.handleAvailableChargeTypeChange(e, id)} />
                                </SXFormHorizontal>
                              ): null}
                            </div>
                   			 	</div>

                				)
                			}
              				</React.Fragment>

            			)}
          			</FetchAndRender>
        			) : null 
        		}
            {
              this.state.view == 'create' || this.state.view == 'delete'? 
              (
                <React.Fragment>
                 <Spinner animation="grow" />
                </React.Fragment>
              ):null
            }
            {
              this.state.showConfirmationDialog ? (<SXModal okButtonTitle={"OK"} showAlert={this.state.showConfirmationDialog} title="Alert" showOKButton={true} handleDismiss={(e)=> this.onAlertDismiss(e)} onOkClick={(e)=> this.deleteChargeType(e)}>
                <b>Are you sure you want to delete this charge?</b> </SXModal>):  (null)
            }
        </React.Fragment>
		);
	}
}
const ServiceChargesInfo = (props) =>{
return (
  <div className="h4">
    {props.selected_service_name} &nbsp;
    <i className="fa fa-reply tipsy_tag" title="Back" onClick={(e) =>  props.onBackButtonPressed(e)} style={{"color": "blue", "cursor": "pointer"}}/>
  </div>
 );
}

const AvailableChargeTypeFormGroup = (props) => {
  var unsubscribedChargesList = props.unsubscribedChargesList;
  var InputGroup = ReactBootstrap.InputGroup;
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;
  
  return (
    <Row>
    {
      unsubscribedChargesList.map(charge => 
      (
        <Col key = {charge.charge[1].id} sm="3" >
          <div className="checkbox-inline">
            <label>
              <input type="checkbox" name={"subscribed"} checked={charge.subscribed} onChange={(e)=>props.onChange(e, charge.charge[1].id)} /> {charge.charge[1].penalty==true? <font color="red">{titleize(charge.charge[1].description)}</font> : titleize(charge.charge[1].description)}
            </label> 
            <br/> 
          </div>
        </Col>
  
      ))
    }
    </Row>
  );
}
const SubscribedChargeTypeForm = (props) =>{
  var subscribedChargesList = props.subscribed_charges_list;
  var Col = ReactBootstrap.Col;
  
  return (
    
      <ReactBootstrap.Row>
      {subscribedChargesList.map(charge => 
      (
        <Col key = {charge.subscribed_charge.id} >
          <div className="form-group">
            <label id={charge.subscribed_charge.id}>{charge.subscribed_charge.penalty? <font color="red">{titleize(charge.subscribed_charge.charge_type)}</font>:titleize(charge.subscribed_charge.charge_type)}</label>
            <i className="fa fa-times fa-fw" title="Delete" onClick={(e)=>props.onDeleteCharge(charge.subscribed_charge.id)} aria-hidden="true"></i>
          </div>
        </Col>
      ))}
      </ReactBootstrap.Row>
    
    
  );
}
