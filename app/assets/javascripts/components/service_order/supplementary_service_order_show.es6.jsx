class SupplementaryServiceOrderShow extends React.Component {
  constructor(props) {
    super(props);
    let today = new Date();
    this.state = {
      requests: { show_request : {url: "/uiapi/supplementary_service_orders/".concat(this.props.id) },
                  //cancelation_reason_code_request:{url:"/uiapi/supplementary_service_orders/get_cancelation_reason_codes/"},
                  //attachments_request :{url:"/uiapi/supplementary_service_orders/".concat(this.props.id).concat("/get_attachments")}
                },
                showModalDialog: false,
                task:'view',
                serviceOrder:{},
                showToast:false,
                toastMessage: '',
                event:{
                  occurred_at:today,
                  description:'',
                  cancelation_reason:''
                },
                cancelation_reason_codes:[],
                events:[],
                tasks:[],
                holds: [],
                vendor_bill_key:1
    };
    this.state.previous_page = this.props.previous_page;
    setRoute("/service_orders/".concat(this.props.id));
    this.focus = this.focus.bind(this);
    //call the following apis after a delay to improve show screen performance..bounce method in utils
    this.fetchAttachmentsAPI = debounce(this.fetchAttachmentsAPI, 200);
    this.fetchCancelationReasonCodesAPI = debounce(this.fetchCancelationReasonCodesAPI, 400);
  }
  
  showToastMessage(message)
  {
    
    this.setState({showToast: true, toastMessage:message});
  }
  onCloseToast(e)
  {
    
    this.setState({showToast: false, toastMessage:'', task:'view'});
    //ReactDOM.render(<SupplementaryServiceOrderShow onBackButtonPressed={(e)=>this.onBackButtonPressed(e)} id={this.props.id}/>, document.getElementById('root') );
    //window.location = "/service_orders/".concat(this.props.id);
  }

  handleModalDialogDismiss(e){

    this.setState({showModalDialog: false, task:'view'});
  }

  onChangeOfInput(e)
  {
    let name = e.target.name;
    let value = e.target.value;
    this.setState(prevState=>({
     
      event:{
        ...prevState.event,
        [name] : value
      }
    }));
  }
  //calling the following 2 apis (fetchAttachments and fetchCancelationReasonCodes) after a delay to improve performance of show screen
  fetchAttachmentsAPI()
  {
    let request = {url:"/uiapi/supplementary_service_orders/".concat(this.props.id).concat("/get_attachments")};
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
            attachments : response.body.attachments,
            isFetching:false

           }));
          
         } else {
         //handle error here
        
          let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
          this.showToastMessage(apiErrorMsg);
 
         }
       })
       .catch(error => {
        console.log("Error while fetching attachments " +error);
        this.setState({isFetching:false});
         
       });
  }
  fetchCancelationReasonCodesAPI()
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

  endTaskAPI(){
    
    let id = this.props.id;
    let end_supplementary_service_order_request = {url:"/uiapi/supplementary_service_orders/".concat(id).concat("/end"), method: "POST", body: null, id: "end_supplementary_service_order_request"}
    request = end_supplementary_service_order_request;
    request.body = {event:this.state.event}; 
    fetchData = new FetchData(request);
    this.setState({isFetching:true})
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          // We need to have a success alert here 
          // and change state
          let eventsList =[];
          response.body.supplementary_service_order.events.map((item)=>{
            eventsList.push({event:{id: item.id, eventable_id: item.eventable_id,
           eventable_type:item.eventable_type,
           event_type: item.event_type, location: item.location,
           description: item.description, occurred_at: item.occurred_at, 
           reported: item.reported, recorded_by: item.recorded_by, recorded_at: item.recorded_at}});

          });
          this.showToastMessage("Successfully completed/ended service  ");   
          let status = response.body.supplementary_service_order.status;
          this.setState(prevState=> ({
            ...prevState,
            serviceOrder: {
              ...prevState.serviceOrder,
              status: status,
              start_date: response.body.supplementary_service_order.start_date,
              actual_completion_date: response.body.supplementary_service_order.actual_completion_date
            },
            event:{
                  description: '',
                  cancelation_reason:'',
                  occurred_at: getToday()
            },
            events: eventsList,
            isFetching:false

           }));
          
         } else {
          //handle error here
          this.setState(prevState=>({
                ...prevState,
                event:{
                  description: '',
                  cancelation_reason:'',
                  occurred_at: getToday()
                },
                isFetching:false
              }));
          let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
          this.showToastMessage(apiErrorMsg);
 
         }
       })
       .catch(error => {
        console.log("Error while completing/ending service order " +error);
        this.setState({isFetching:false});
         
       });
       this.stateUpdateOnTaskCompletion();

    
  }
  startTaskAPI()
  {
    
   let id = this.props.id;
   let start_supplementary_service_order_request = {url:"/uiapi/supplementary_service_orders/".concat(id).concat("/start"), method: "POST", body: null, id: "start_supplementary_service_order_request"}
    request = start_supplementary_service_order_request;
    request.body = {event:this.state.event}; 
    fetchData = new FetchData(request);
    this.setState({isFetching:true})
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          // We need to have a success alert here 
          // and change state
          
          let eventsList =[];
          response.body.supplementary_service_order.events.map((item)=>{
            eventsList.push({event:{id: item.id, 
              eventable_id: item.eventable_id, eventable_type:item.eventable_type,
              event_type: item.event_type, location: item.location, 
              description: item.description, occurred_at: item.occurred_at, 
              reported: item.reported, recorded_by: item.recorded_by, recorded_at: item.recorded_at}});

          });
          this.showToastMessage("Successfully started service  ");   
           let status = response.body.supplementary_service_order.status;
           this.setState(prevState=> ({
            ...prevState,
            serviceOrder: {
              ...prevState.serviceOrder,
              status: status,
              start_date: response.body.supplementary_service_order.start_date
            },
            event:{
                  description: '',
                  cancelation_reason:'',
                  occurred_at: getToday()
            },
            events: eventsList,
            isFetching:false

           }));
                  
         } else {
          // handle error here
          this.setState(prevState=>({
                ...prevState,
                event:{
                  description: '',
                  cancelation_reason:'',
                  occurred_at: getToday()
                },
                isFetching:false
              }));
          let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
          this.showToastMessage(apiErrorMsg);
          
         }
       })
       .catch(error => {
        console.log("Error while canceling service order " +error);
        this.setState({isFetching:false});
         
       });
       this.stateUpdateOnTaskCompletion();
    
  }
  
  stateUpdateOnTaskCompletion()
  {
    this.setState({showConfirmationDialog: false, showModalDialog:false});
    this.focus();
    
  }
  openNewTabForPrint()
  {
    const printUrl = "/service_orders/".concat(this.props.id).concat("/print") ; //just this for now
    window.open(printUrl, "_blank")
  }
  attach_document()
  {
    const attachmentUrl = "/attachments/new?attachable_type=SupplementaryServiceOrder&attachable_id=".concat(this.props.id);
    window.open(attachmentUrl, "_parent");
  }

  onActionButtonClick(action)
  {
    event.preventDefault();
    switch(action)
    {
      case 'end_task': this.setState({showModalDialog: true, task:'end_task'});
            break;
      case 'show_hold_msg': this.setState({showModalDialog: false, task:'show_hold_msg'});
            break;
      case 'start_task': this.setState({showModalDialog: true, task:'start_task'});
            break;
      case 'execute_task': this.setState({showModalDialog: true, task:'execute_task'});
            break;
      case 'cancel_task': this.setState({showModalDialog: true, task:'cancel_task'});
            break;
      case 'record_general_event' : this.setState({showModalDialog:true, task: 'record_general_event'});
            break;
      case 'edit_task': this.setState({showModalDialog:true, task:'edit_task'});
            break;
      case 'print_so': this.openNewTabForPrint();
            break;
      case 'attach_document': this.setState({showModalDialog: true, task: 'attach_document'})
            break;
      case 'add_hold': this.setState({showModalDialog: true, task: 'add_hold'})
            break;
      case 'remove_hold': this.setState({showModalDialog: true, task: 'remove_hold'})
            break;
      case 'add_additional_charges' : this.setState({showModalDialog: true, task: 'add_additional_charges'});
            break;
      default:
            break;

    }
  }
  onRequestMount(resp, requestHadError)
  {
    if(!requestHadError)
    {
      let eventsList =[];
      let tasksList = [];
      
          resp.show_request.response.supplementary_service_order.events.map((item)=>{
               eventsList.push({event:
             {
              id: item.id, 
              eventable_id: item.eventable_id,
              eventable_type: item.eventable_type,
              event_type: item.event_type,
              location: item.location,
              description: item.description,
              occurred_at: item.occurred_at,
              reported: item.reported,
              recorded_by: item.recorded_by,
              recorded_at: item.recorded_at}});

            });
                      //attachments: resp.attachments_request.response.attachments,
                      //cancelation_reason_codes: resp.cancelation_reason_code_request.response.cancelation_reason_codes});
          this.fetchAttachmentsAPI();
          this.fetchCancelationReasonCodesAPI();
           resp.show_request.response.supplementary_service_order.ct_tasks.map((item)=>{
            let _closed_at = item.closed_at? convertDateString (new Date(item.closed_at)): null;
               tasksList.push({task:
             {
              id: item.id,
              task_type_name: item.task_type_name,
              task_facility: item.task_facility,
              created_at: convertDateString(new Date(item.created_at)),
              status: item.status,
              execution_status: item.execution_status,
              closed_at: _closed_at,
              }});
            });
        this.setState({serviceOrder: resp.show_request.response.supplementary_service_order,
                      events: eventsList, tasks: tasksList});
      }
    
  }

  focus(){
    window.scrollTo(0, 0);
  }

  onBackButtonPressed(e)
  {
    e.preventDefault();
    if (this.state.previous_page && this.state.previous_page.length > 0)
    {
      window.location = this.state.previous_page
    }
    else
    {
     window.location = "/service_orders"; //go back to list view
    }
  }
  
  onBackButtonPressedForEdit(e){
    
    this.setState({
      task: 'view',
      showModalDialog: false
    });
  }
  successfulExecutionOfService(service_order)
  {
    
    let eventsList =[];
    service_order.events.map((item)=>{
    eventsList.push({event:
          {id: item.id,
          eventable_id: item.eventable_id,
          eventable_type:item.eventable_type, 
          event_type: item.event_type,
          location: item.location, 
          description: item.description,
          occurred_at: item.occurred_at, 
          reported: item.reported, 
          recorded_by: item.recorded_by, 
          recorded_at: item.recorded_at}});

      });
    this.showToastMessage("Successfully executed service");
    this.setState(prevState=> ({
            ...prevState,
            serviceOrder: {
              ...prevState.serviceOrder,
              status: service_order.status,
              actual_completion_date: service_order.actual_completion_date,
              start_date: service_order.start_date,
              supplementary_service_order_lines: service_order.supplementary_service_order_lines
              
            },
            events: eventsList

           }));
     this.stateUpdateOnTaskCompletion();
    
  }
  unsuccessfulExecutionOfService(error)
  {
    this.showToastMessage(error);
     this.stateUpdateOnTaskCompletion();
  }

   successfulCancelationOfService(status, events)
  {
    let eventsList =[];
      events.map((item)=>{
        eventsList.push({event:{id: item.id, eventable_id: item.eventable_id,
          eventable_type:item.eventable_type, event_type: item.event_type, 
          location: item.location, description: item.description, occurred_at: item.occurred_at, 
          reported: item.reported, recorded_by: item.recorded_by, recorded_at: item.recorded_at}});

      });
    this.showToastMessage("Successfully canceled service");
    this.setState(prevState=> ({
            ...prevState,
            serviceOrder: {
              ...prevState.serviceOrder,
              status: status
            },
            events: eventsList

           }));
     this.stateUpdateOnTaskCompletion();
    
  }
  unsuccessfulCancelationOfService(error)
  {
    this.showToastMessage(error);
     this.stateUpdateOnTaskCompletion();
  }
  successfulRecordingOfEvent(events)
  {
      this.showToastMessage("Successfully recorded event");
      this.setState(prevState=>({
        ...prevState,
        events: events
      }));
      this.stateUpdateOnTaskCompletion();
  }
  unsuccessfulRecordingOfEvent(error)
  {
     this.showToastMessage(error);
     this.stateUpdateOnTaskCompletion();
  }
  successfulChangeHoldStatus(service_order)
  {
    this.showToastMessage("Successfully changed hold status");
    let eventsList =[];
    service_order.events.map((item)=>{
    eventsList.push({event:
          {id: item.id,
          eventable_id: item.eventable_id,
          eventable_type:item.eventable_type, 
          event_type: item.event_type,
          location: item.location, 
          description: item.description,
          occurred_at: item.occurred_at, 
          reported: item.reported, 
          recorded_by: item.recorded_by, 
          recorded_at: item.recorded_at}});

      });
    
    this.setState(prevState=> ({
            ...prevState,
            serviceOrder: {
              ...prevState.serviceOrder,
              status: service_order.status,
              show_hold_button: service_order.show_hold_link,
              show_hold_unlock_button: service_order.show_unlock_hold_link,
              holds_title: service_order.holds_title
            },
            events: eventsList

    }));
    this.stateUpdateOnTaskCompletion();
  }

  unsuccessfulChangeHoldStatus(error)
  {
    this.showToastMessage(error);
    this.stateUpdateOnTaskCompletion();
  }

  successfulAdditionOfCharges(msg, vendor_bill)
  {
    this.showToastMessage(msg);
    this.stateUpdateOnTaskCompletion();
    this.setState({vendor_bill_key: Math.random()}); //this is important to update the vendor bill
    
  }

  unSuccessfulAdditionOfCharges(error)
  {
    this.showToastMessage(error);
    this.stateUpdateOnTaskCompletion();
    
  }

  onEventClick(selectedEvent)
  {
    event.preventDefault();
    var events_audit_path = window.location.href.replace(/(\/(service_orders)).*/, "/events/" .concat(selectedEvent.id).concat('/notification_audits?eventable_id=').concat(selectedEvent.eventable_id).concat('&eventable_type=').concat(selectedEvent.eventable_type));
    javascript:location.href = events_audit_path;
    
    
  }
  onTaskClick(selectedTask)
  {
    event.preventDefault();
    var events_audit_path = window.location.href.replace(/(\/(service_orders)).*/, "/task_dashboards/".concat('show_task_detail/').concat(selectedTask.id).concat('?from_entity=true'));
    javascript:location.href = events_audit_path;
  }

  successfulUpdateOfCharges(message)
  {
    this.showToastMessage(message);
    this.focus();
  }
  
  unsuccessfulUpdateOfCharges(error)
  {
    this.showToastMessage(error);
    this.focus();
  }
  onSuccessfulAttachment(attachment)
  {
    this.showToastMessage("Document was attached Successfully");
    this.setState({showModalDialog:false, task:'view'});
    let attachments = this.state.attachments;
    attachments = attachments.concat(attachment);
    this.setState({attachments:attachments});
    
    this.focus();
  }
  onUnsuccessfulAttachment(error)
  {
    this.showToastMessage(error);
    this.setState({showModalDialog:false, task:'view'});
    this.focus();
  }
  onDeleteAttachmentClick(id)
  {
    this.setState({showModalDialog:true, attachment_id: id, task:"delete_attachment"})
  }
  deleteAttachment(e)
  {
    e.preventDefault();
    let id = this.state.attachment_id;
    let delete_attachment_request = {url:"/uiapi/attachments/".concat(id).concat("?attachable_type=SupplementaryServiceOrder&attachable_id=").concat(this.props.id), method: "DELETE", body: null, id: "delete_attachment_request"}
    request = delete_attachment_request;
    fetchData = new FetchData(request);
    this.setState({isFetching:true})
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          // We need to have a success alert here 
          // and change state
          
          this.showToastMessage("Successfully deleted attachment");   
          //this.setState({isFetching:false }) ;     
          this.setState(prevState=>({
                ...prevState,
                attachments: this.state.attachments.filter(attachment => attachment.attachment.id !== id),
                isFetching:false
              }));   
                  
         } else {
          // handle error here
          this.setState({isFetching:false});
          let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
          this.showToastMessage(apiErrorMsg);
          
         }
       })
       .catch(error => {
        console.log("Error while deleting attachment for service order " +error);
        this.setState({isFetching:false});
         
       });
       this.stateUpdateOnTaskCompletion();
  }

  
  render() {
    const today = new Date();
    return (
      <IfAuthorized privileges={["view_supplementary_service_orders", "manage_supplementary_service_orders"]} displayForNotAuthorized={DisplayForNotAuthorizedFullWidth}>
          {this.state.task !='edit_task'? 
            (<FetchAndRender requests= {this.state.requests} onMount={(resp, requestHadError)=>this.onRequestMount(resp, requestHadError)}>
              {({responses, requestHadError}) => (
                <React.Fragment>
                {requestHadError ? (
                  <div> <h3>{this.props.onBackButtonPressed ? <PageTitleWithBackButton title={responses.show_request.error.exception.message} showBackButton={true} onBackButtonPressed={(e)=>this.props.onBackButtonPressed(e)}/> : <PageTitleWithBackButton title={responses.show_request.error.exception.message} showBackButton={true} onBackButtonPressed={(e)=>this.onBackButtonPressed(e)}/>}</h3> </div>
                ) : (
                  <div>
                    {this.state.showToast == true ?(<SXToast message={this.state.toastMessage} show={this.state.showToast} onCloseToast={(e)=>this.onCloseToast(e)}/>):null}
                    {this.props.onBackButtonPressed ? <PageTitleWithBackButton title="Service Order" showBackButton={true} onBackButtonPressed={(e)=>this.props.onBackButtonPressed(e)}/> : <PageTitleWithBackButton title="Service Order" showBackButton={true} onBackButtonPressed={(e)=>this.onBackButtonPressed(e)}/>}
                    <AuthContext.Consumer>
                      {({login, privileges, company_id, login_details}) => (

                        <SSOShowComponents 
                          onActionButtonClick= {(action)=>this.onActionButtonClick(action)} 
                          service_order= {this.state.serviceOrder} 
                          events={this.state.events}
                          tasks ={this.state.tasks}
                          attachments={this.state.attachments}
                          onEventClick={(event)=>this.onEventClick(event)}
                          onTaskClick={(event)=>this.onTaskClick(event)}
                          vendor_bill_key={this.state.vendor_bill_key}
                          successfulUpdateOfCharges={(message)=>this.successfulUpdateOfCharges(message)}
                          unsuccessfulUpdateOfCharges={(error)=>this.unsuccessfulUpdateOfCharges(error)}
                          onDeleteAttachmentClick={(id)=>this.onDeleteAttachmentClick(id)}
                          login_details = {login_details}
                        />
          
                      )}
                  </AuthContext.Consumer>
                   
                  </div>
                )}
                </React.Fragment>
              )}
            </FetchAndRender>)
          :null}
          {this.state.task === 'start_task' &&this.state.showModalDialog ? (<SXDialogForm 
                                                                           title={"Start Service"}
                                                                            onChangeOfInput={(e)=>this.onChangeOfInput(e)}
                                                                            
                                                                            handleDismiss={(e)=>this.handleModalDialogDismiss(e)} 
                                                                            handleSubmit={(e)=>this.startTaskAPI(e)} 
                                                                            showModalDialog={this.state.showModalDialog}
                                                                            date_field_name={'occurred_at'}
                                                                            date_field_default_value={today}
                                                                            notes_field_name={'description'}
                                                                            service_order_id={this.props.id}/>)
          : (null)}
          {this.state.task === 'end_task' && this.state.showModalDialog ? (<SXDialogForm
                                                                           title={"Complete Service"}
                                                                           onChangeOfInput={(e)=>this.onChangeOfInput(e)}
                                                                           handleDismiss={(e)=>this.handleModalDialogDismiss(e)}
                                                                           handleSubmit={(e)=>this.endTaskAPI(e)}
                                                                           date_field_name={'occurred_at'}
                                                                           date_field_default_value={today}
                                                                           notes_field_name={'description'}
                                                                           showModalDialog={this.state.showModalDialog}
                                                                           service_order_id={this.props.id}/>)
           : (null)}
           {this.state.task === 'show_hold_msg' && this.state.showModalDialog ? (<SXDialogForm
                                                                           title={""}
                                                                           onChangeOfInput={(e)=>this.onChangeOfInput(e)}
                                                                           handleDismiss={(e)=>this.handleModalDialogDismiss(e)}
                                                                           handleSubmit={(e)=>this.endTaskAPI(e)}
                                                                           date_field_name={'occurred_at'}
                                                                           date_field_default_value={today}
                                                                           notes_field_name={'description'}
                                                                           showModalDialog={this.state.showModalDialog}
                                                                           service_order_id={this.props.id}/>)
           : (null)}
           {this.state.task === 'cancel_task' && this.state.showModalDialog ?
            (<SupplementaryServiceOrderCancelForm id ={this.props.id}
              
              reasons_list={this.state.cancelation_reason_codes}
              handleDismiss={(e)=>this.handleModalDialogDismiss(e)}
              successfulCancelationOfService={(status, events)=>this.successfulCancelationOfService(status, events)}
              unsuccessfulCancelationOfService={(error)=>this.unsuccessfulCancelationOfService(error)}
              />)
           : (null)}
           {this.state.task === 'execute_task' && this.state.showModalDialog ?
            
              (<ExecuteTaskForm  service_order_id = {this.props.id}
                               supplementary_service_order_lines={this.state.serviceOrder.supplementary_service_order_lines} 
                               task={'Execute'}
                               successfulExecutionOfService={(status)=>this.successfulExecutionOfService(status)}
                               unsuccessfulExecutionOfService={(error) => this.unsuccessfulExecutionOfService(error)}
                               handleDismiss={(e)=>this.handleModalDialogDismiss(e)}
                               />):(null)}
           {this.state.task === 'record_general_event' && this.state.showModalDialog ?(<SXRecordEventForm
                                                                                        id={this.state.serviceOrder.id}
                                                                                        controller_name={"supplementary_service_orders"}
                                                                                        method_name = {"get_facility"}
                                                                                        handleDismiss={(e)=> this.handleModalDialogDismiss(e)}
                                                                                        successfulRecordingOfEvent={(events)=>this.successfulRecordingOfEvent(events)}
                                                                                        unsuccessfulRecordingOfEvent={(error)=>this.unsuccessfulRecordingOfEvent(error)}/>) 
           :(null)}

           {this.state.task == 'edit_task' && this.state.showModalDialog ? (<SupplementaryServiceOrderForm
                                                id ={this.state.serviceOrder.id} 
                                                view={"edit"} 
                                                pageTitle={"Edit Service Order: "+this.state.serviceOrder.number} 
                                                service_category_name={this.state.serviceOrder.service_category_name} 
                                                onBackButtonPressed={(e)=>this.onBackButtonPressedForEdit(e)} />):(null)
           }
           {
              this.state.task == 'attach_document' && this.state.showModalDialog ? 
              (
                <AttachDocumentForm company_id={this.state.serviceOrder.company_id} 
                                    id={this.props.id} showAlert={this.state.showModalDialog}
                                    handleDismiss={(e)=>this.handleModalDialogDismiss(e)} 
                                    attachable_type={"SupplementaryServiceOrder"}
                                    onSuccessfulAttachment={(msg)=>this.onSuccessfulAttachment(msg)} 
                                    onUnsuccessfulAttachment={(msg)=>this.onUnsuccessfulAttachment(msg)}/>
                
              ):null
           }
           {
            this.state.task == 'delete_attachment' && this.state.showModalDialog ? 
              (
                  <SXModal showOKButton={true} okButtonTitle="Delete" showAlert={this.state.showModalDialog} title={"Delete Attachment"} handleDismiss={(e)=> this.handleModalDialogDismiss(e)} showOKButton={true} onOkClick={(e)=> this.deleteAttachment(e)}>
                    Are you sure you want to delete this attachment?
                  </SXModal>
              ): null

           }
           {
            this.state.task == 'add_hold' && this.state.showModalDialog ? 
              (
                  (<SXChangeHoldStatusForm id={this.state.serviceOrder.id}
                                      controller_name={"supplementary_service_orders"}
                                      title = {"Add " +this.state.serviceOrder.number+" on Hold"}
                                      method_name = {"edit_hold_status"}
                                      unlock = {false}                                  
                                      parent_type = {"SupplementaryServiceOrder"}
                                      type = {"SupplementaryServiceOrder"}
                                      handleDismiss={(e)=> this.handleModalDialogDismiss(e)}
                                      successfulChangeHoldStatus={(service_order)=>this.successfulChangeHoldStatus(service_order)}
                                      unsuccessfulChangeHoldStatus={(error)=>this.unsuccessfulChangeHoldStatus(error)}/>)
              ): null

           }
           {
            this.state.task == 'remove_hold' && this.state.showModalDialog ? 
              (
                  (<SXChangeHoldStatusForm id={this.state.serviceOrder.id}
                                      controller_name={"supplementary_service_orders"}
                                      title = {"Remove " +this.state.serviceOrder.number+" from Hold"}
                                      method_name = {"edit_hold_status"}
                                      unlock = {true}
                                      parent_type = {"SupplementaryServiceOrder"}
                                      type = {"SupplementaryServiceOrder"}
                                      handleDismiss={(e)=> this.handleModalDialogDismiss(e)}
                                      successfulChangeHoldStatus={(service_order)=>this.successfulChangeHoldStatus(service_order)}
                                      unsuccessfulChangeHoldStatus={(error)=>this.unsuccessfulChangeHoldStatus(error)}/>)
              ): null

           }
           {
            this.state.task == 'add_additional_charges' && this.state.showModalDialog ?
            (
              <AdditionalChargeForm  
                bill_for="Vendor"
                edit_priveleges={["can_revise_vendor_charges"]} 
                chargeableType={"TransportOrder"} 
                revisionFor={"Service Order"} 
                chargeable_id={this.state.serviceOrder.vendor_supplementary_service_order_bill.supp_service_order_bill.id}
                service_order_id= {this.state.serviceOrder.id}
                modalTitle={"Additional Charges for "+this.state.serviceOrder.number}
                handleDismiss={(e)=> this.handleModalDialogDismiss(e)} 
                successfulAdditionOfCharges={(msg, vendor_bill)=> this.successfulAdditionOfCharges(msg, vendor_bill)} 
                unSuccessfulAdditionOfCharges={(msg)=>this.unSuccessfulAdditionOfCharges(msg)} 
              />
            ) : null
           }
         
        </IfAuthorized>
     );
  }
}

const SSOShowComponents = (props) => {

  var Card = ReactBootstrap.Card;
  var CardGroup = ReactBootstrap.CardGroup;
  var CardDeck = ReactBootstrap.CardDeck;
  var Container = ReactBootstrap.Container;
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;
  var STATUS_CANCELED = "Canceled";
  var STATUS_COMPLETED = 'Completed';
  var STATUS_CREATED ='Created';
  var STATUS_IN_PROGRESS= "In Progress";
  var current_status = props.service_order.status;
  let tasks ={showEditTask: true, showExecuteTask: false, showStartTask: false, showCancelTask: false, showEndTask: false, showHoldMessgaeForStart: false, showHoldMessgae: false, 
              showHoldMessgaeForExecute: false, showHoldTask: props.service_order.show_hold_button, showUnlockHoldTask: props.service_order.show_hold_unlock_button };

  let start_date = props.service_order.start_date? new Date(props.service_order.start_date): null;
  let end_date = (props.service_order.status === "Completed") ? (props.service_order.actual_completion_date? new Date(props.service_order.actual_completion_date ): null ): null;
  let requested_completion_date = new Date(props.service_order.requested_completion_date);
  let effective_start_date = (props.service_order.applicable_start_date )? new Date(props.service_order.applicable_start_date) : null;
  let effective_end_date = (props.service_order.applicable_end_date)? new Date(props.service_order.applicable_end_date) : null;
  let start_date_str;
  let end_date_str;
  let requested_completion_date_str;
  let effective_start_date_str;
  let effective_end_date_str;

  (start_date) ? start_date_str = convertDateString(start_date) : start_date_str= '';
  (requested_completion_date)? requested_completion_date_str = convertDateString(requested_completion_date): requested_completion_date_str ='';
  (end_date)? end_date_str = convertDateString(end_date) : end_date_str= '';
  (effective_start_date)? effective_start_date_str = convertDateString(effective_start_date) : effective_start_date= '';
  (effective_end_date)? effective_end_date_str = convertDateString(effective_end_date) : effective_end_date= '';

  var showButtonsForVendor = props.login_details.is_vendor_login && props.service_order.can_vendor_edit_service_order == true;
  var showButtonsForCustomer = props.login_details.is_customer_login && props.service_order.can_customer_edit_service_order == true;
  
  //all show/execute/complete button statuses
  if (current_status === STATUS_CREATED && props.service_order.can_start_execute_service)
  {
    if(props.service_order.service_provided_by_vendor == true && props.service_order.service_provider_name)
    {
      tasks.showStartTask = true; //a person can start this task iff this service is provided by vendor and vendor exists
    }
    if(props.service_order.service_provided_by_vendor !=true && props.service_order.service_provider_id)
    {
      tasks.showStartTask = true;
    }
    
    if(tasks.showStartTask) //same conditions as start task to be applied here
    {
      if(props.service_order.supplementary_service_order_lines.length> 0)
      {
        tasks.showExecuteTask = true; 
      }
      else{
        tasks.showEndTask = true;
      }
    }
  }
  if(current_status === STATUS_IN_PROGRESS && props.service_order.can_start_execute_service){
    
    tasks.showEndTask = true;
    if(props.service_order.supplementary_service_order_lines.length> 0)
    {
      tasks.showExecuteTask = true; 
    }
    
  }
  //cancel button status
  if(current_status == STATUS_CREATED)
  {
    tasks.showCancelTask = props.login_details.is_shipx_customer_login ? true : (showButtonsForVendor || showButtonsForCustomer) ;
  }
  //edit task button status
  if(current_status === STATUS_COMPLETED || current_status === STATUS_CANCELED || ( props.login_details.is_vendor_login && (props.service_order.can_vendor_edit_service_order == false)) || ( props.login_details.is_customer_login && (props.service_order.can_customer_edit_service_order == false)))
  {
    tasks.showEditTask = false;
  }
  //hold task button status
  if(current_status === STATUS_COMPLETED || current_status === STATUS_CANCELED)
  {
    tasks.showHoldTask = false;
    tasks.showUnlockHoldTask = false;
  }

  if(tasks.showStartTask && props.service_order.show_hold_unlock_button)
  {
     tasks.showStartTask = false;
     tasks.showHoldMessgaeForStart = true;
  }

  if(tasks.showEndTask && props.service_order.show_hold_unlock_button)
  {
     tasks.showEndTask = false;
     tasks.showHoldMessgae = true;
  }

   if(tasks.showExecuteTask && props.service_order.show_hold_unlock_button)
  {
     tasks.showExecuteTask = false;
     tasks.showHoldMessgaeForExecute = true;
  }
  var showAddAdditionalCharges = props.service_order.vendor_supplementary_service_order_bill && (props.login_details.is_shipx_customer_login || showButtonsForCustomer || showButtonsForVendor);
  var additional_charges_privileges = ["can_add_additional_vendor_charge"]
  var taskButtonList=[{key: 'edit', action:"edit_task", title:"Edit Service Order", className:"fa fa-edit", show:tasks.showEditTask, privileges:["manage_supplementary_service_orders"]},
                      {key: "hold_status_lock", action: 'add_hold', title: "Add Hold", className: "fa fa-lock" , show: tasks.showHoldTask, privileges:["can_add_sso_on_hold"]},
                      {key: "hold_status_unlock", action: 'remove_hold', title: "Remove Hold", className: "fa fa-unlock" , show: tasks.showUnlockHoldTask, privileges:["can_remove_sso_from_hold"]},
                      {key:'start', action:"start_task", title:"Start Service", className:"fa fa-play-circle", show:tasks.showStartTask, privileges:["execute_supplementary_service_orders"]},
                      {key:'hide_start', action:"show_hold_msg", title:"Service order is on Hold.", className:"fa fa-play-circle", show:tasks.showHoldMessgaeForStart, privileges:["execute_supplementary_service_orders"]},
                      {key: 'end', action: "end_task", title: "Complete Service", className:"fa fa-check-circle", show:tasks.showEndTask, privileges:["execute_supplementary_service_orders"]},
                      {key: 'hide_end', action: "show_hold_msg", title: "Service order is on Hold.", className:"fa fa-check-circle", show:tasks.showHoldMessgae, privileges:["execute_supplementary_service_orders"]},
                      {key:'execute', action: "execute_task", title: "Execute Service", className:"fa fa-tasks", show: tasks.showExecuteTask, privileges:["execute_supplementary_service_orders"]},
                      {key:'hide_execute', action: "show_hold_msg", title: "Service order is on Hold.", className:"fa fa-tasks", show: tasks.showHoldMessgaeForExecute, privileges:["execute_supplementary_service_orders"]},
                      {key:'cancel', action: "cancel_task", title: "Cancel Service", className:"fa fa-times", show: tasks.showCancelTask, privileges:["cancel_supplementary_service_orders"]},
                      {key: 'record_event', action: "record_general_event", title: "Record Event", className:"fa fa-comment", show: true},
                      {key: 'print', action: "print_so", title: "Print Service Order", className:"fa fa-print", show: true, privileges:["view_supplementary_service_orders", "manage_supplementary_service_orders"]},
                      {key: 'attach_document', action: 'attach_document', title: "Attach Documents", className: "fa fa-paperclip", show: true, privileges:["view_supplementary_service_orders", "manage_supplementary_service_orders"]},
                      {key: 'add_additional_charges', action: 'add_additional_charges', title: 'Additional Charges', className: "fa fa-plus tipsy_tag", show: showAddAdditionalCharges  , privileges: additional_charges_privileges}
                      ];

  return (
    <Card>
      <Card.Header>
        <Row >
          <Col sm="4">
            Service Order:&nbsp;&nbsp;  <b style={{fontSize:'24px'}}> {props.service_order.number} </b>
            { props.service_order.show_hold_unlock_button ? (<SXHoldButton title = {props.service_order.holds_title} object = {"SSO"}/>) :(null)}
          </Col>
          <Col sm={{ span: 4, offset: 4}}>
            <AddTaskButtons taskButtonList={taskButtonList} onActionButtonClick={(action)=>props.onActionButtonClick(action)}/>
          </Col>
        </Row>
      </Card.Header>
      <Card.Body>
        <CardGroup>
          <Card >
            <Card.Body>
              <Container fluid="true">
                <Row >
                  <Col><SXLabelAndValue label="Status" value={props.service_order.status} /></Col>
                  <Col><SXLabelAndValue label="Facility" value={props.service_order.executed_facility_name} /></Col>
                  <Col>{props.service_order.executed_facility_id != props.service_order.facility_id ? <SXLabelAndValue label="Managed by Facility" value={props.service_order.facility_name} /> : null} </Col>
                </Row>
                { (props.service_order.provided_for_summary == null || props.service_order.provided_for_summary == ""  ) ? (
                    null ) : (
                  <Row >
                    <Col sm={4}>
                      <SXLabelAndValue label="Requested For" value={props.service_order.provided_for_summary} link={props.service_order.provided_for_url} />
                    </Col> 
                  </Row>
                ) } 
                <Row >
                  <Col><SXLabelAndValue label="Service" value={props.service_order.provided_service_option_name} /></Col>
                  <Col>
                    { props.service_order.provided_service_option_is_inter_branch == true ? 
                      (<SXLabelAndValue label="Reference " value={(props.service_order.customer_reference) ? (props.service_order.customer_reference || "" ) : ("") } />)
                     : (<SXLabelAndValue label="Customer " value={(props.service_order.customer_name) ? (props.service_order.customer_name || "" ) + " / " + (props.service_order.customer_reference || "" ) : ("N/A") } /> )}
                  </Col>
                  <Col>
                    { props.service_order.provided_service_option_is_inter_branch == true ? 
                      (
                        <SXLabelAndValue label="Vendor " value={(props.service_order.service_provider_name || "") } />
                      )
                      :
                      (
                        <SXLabelAndValue label="Vendor " value={(props.service_order.service_provided_by_vendor) ? (props.service_order.service_provider_name || "") + " / " + (props.service_order.vendor_reference || "") : (props.service_order.service_provider_name ? (props.service_order.service_provider_name || "") : "N/A") } />
                      )
                    }
                  </Col>
                </Row>
              </Container>
            </Card.Body>
          </Card>
        </CardGroup>
        <br />
        <CardGroup>
          <Card>
            <Card.Body>
              <Container fluid = "true" >
                <Row >
                  <Col><SXLabelAndValue label="Requested Date" value={requested_completion_date_str} /></Col>
                  <Col><SXLabelAndValue label="Start Date" value={start_date_str} /></Col>
                  <Col><SXLabelAndValue label="Completion Date" value = {end_date_str} /></Col>
                </Row>
                {(props.service_order.provided_service_option_applicable_dates_mandatory && props.service_order.service_category_name === "Generic Supplementary" || props.service_order.service_category_name === "Vehicle Supplementary" ) ? ( 
                  <Row > 
                    <Col><SXLabelAndValue label="Effective Start Date" value={effective_start_date_str} /> </Col>
                    <Col><SXLabelAndValue label="Effective End Date" value={effective_end_date_str} /> </Col>
                    <Col></Col>
                  </Row>
                ) : ( null ) } 
                {(props.service_order.provided_service_option_is_inter_branch == true || props.service_order.customer_facility_name) ? ( 
                  <Row > 
                    <Col sm={4}><SXLabelAndValue label="Customer Facility" value={props.service_order.customer_facility_name} /> </Col>
                    <Col></Col>
                  </Row>
                ) : ( null ) }
                <Row >
                  {(props.service_order.service_label_for_ref_1.trim() || props.service_order.ref_1) ? (
                  <Col sm="4" ><SXLabelAndValue label={((props.service_order.service_label_for_ref_1) ? (props.service_order.service_label_for_ref_1.trim() || "Ref #1") : "Ref #1")}
                   value={props.service_order.ref_1} /></Col> ) : ( null ) }
                  {(props.service_order.service_label_for_ref_2.trim() || props.service_order.ref_2) ? (
                  <Col sm="4" ><SXLabelAndValue label={((props.service_order.service_label_for_ref_2) ? (props.service_order.service_label_for_ref_2.trim() || "Ref #2") : "Ref #2")} value={props.service_order.ref_2} /></Col> ) : ( null ) }
                  {(props.service_order.service_label_for_ref_3.trim() || props.service_order.ref_3) ? (
                  <Col sm="4" ><SXLabelAndValue label={((props.service_order.service_label_for_ref_3) ? (props.service_order.service_label_for_ref_3.trim() || "Ref #3") : "Ref #3")} value={props.service_order.ref_3} /></Col> ) : ( null ) }
                </Row>
                <Row >
                  {(props.service_order.service_label_for_ref_4.trim() || props.service_order.ref_4) ? (
                  <Col sm="4"> <SXLabelAndValue 
                      label={((props.service_order.service_label_for_ref_4) ? (props.service_order.service_label_for_ref_4.trim() || "Ref #4") : "Ref #4: ")} 
                      value={props.service_order.ref_4} />
                  </Col> ) : ( null ) }
                  {(props.service_order.service_label_for_ref_5.trim() || props.service_order.ref_5) ? (
                  <Col sm="4">
                    <SXLabelAndValue
                      label={((props.service_order.service_label_for_ref_5) ? (props.service_order.service_label_for_ref_5.trim() || "Ref #5") : "Ref #5: ") } 
                      value={props.service_order.ref_5} />
                  </Col> ) : ( null ) }
                  
                </Row>
                
              </Container>
            </Card.Body>
          </Card>
        </CardGroup>
        <br />
        {props.service_order.supplementary_service_order_lines.length > 0 ? (
          <CardGroup>
          <Card>
            <Card.Body>
              <SXTable striped responsive >
                <thead>
                  <tr>
                    <th sm="5" > Service Item </th>
                    <th sm="3" > Unit Type </th>
                    <th sm="2" > Units </th>
                    <th sm="2" > Units Completed </th>
                  </tr>
                </thead>
                <tbody>
                  {props.service_order.supplementary_service_order_lines.map((service_order_line) => 
                  (<tr key={service_order_line.id}>
                    <td>{service_order_line.service_item.display_name}</td>
                    <td>{service_order_line.unit_type}</td>
                    <td>{service_order_line.units}</td>
                    <td>{service_order_line.units_completed}</td>
                  </tr>)
                  )}
                </tbody>
              </SXTable>
            </Card.Body>
          </Card>
        </CardGroup>) : null}
        <br />
        <div>
          
          {(props.service_order.customer_supplementary_service_order_bill) ? (
            <IfAuthorized privileges={["view_charges", "edit_service_order_charges"]} displayForNotAuthorized={DisplayForNotAuthorizedNull}>
            <BillViewForm bill_for="Customer" 
            link_to_invoice_type={props.service_order.provided_service_option_is_inter_branch == true ? "Internal" : "Customer"}
            link_to_credit_debit_note_invoice = {props.service_order.service_is_credit_or_debit_note ? "invoice_type=negative_note&type=customer": null}
            bill_id = {props.service_order.customer_supplementary_service_order_bill.supp_service_order_bill.id}
            service_order_id={props.service_order.id}
            service_order_status={props.service_order.status}
            service_is_credit_or_debit_note = {props.service_order.service_is_credit_or_debit_note}
            payments={props.service_order.customer_supplementary_service_order_bill.supp_service_order_bill.shipper_payments}
            successfulUpdateOfCharges={(msg)=>props.successfulUpdateOfCharges(msg)}
            unsuccessfulUpdateOfCharges={(error)=>props.unsuccessfulUpdateOfCharges(error)}
            onActionButtonClick={(action)=>props.onActionButtonClick(action)}
            canManipulateCharges ={props.login_details.is_shipx_customer_login || showButtonsForCustomer || showButtonsForVendor} 
            />
            </IfAuthorized>
          ) : (<IfAuthorized privileges={["view_charges", "edit_service_order_charges"]} displayForNotAuthorized={DisplayForNotAuthorizedNull}><NoBill bill_for="Customer"/></IfAuthorized>)
          }
          <br/>
          {
            (props.service_order.vendor_supplementary_service_order_bill) ? (
            <IfAuthorized privileges={["view_procurement_charges", "edit_procurement_service_order_charges"]} displayForNotAuthorized={DisplayForNotAuthorizedNull}>
            <BillViewForm key ={props.vendor_bill_key} bill_for="Vendor" 
            link_to_invoice_type={props.service_order.provided_service_option_is_inter_branch == true ? "Internal" : "Vendor"}
            link_to_credit_debit_note_invoice = {props.service_order.service_is_credit_or_debit_note ? "invoice_type=negative_note&type=vendor": null}
            service_is_credit_or_debit_note = {props.service_order.service_is_credit_or_debit_note}
            service_order_status={props.service_order.status}
            successfulUpdateOfCharges={(msg)=>props.successfulUpdateOfCharges(msg)}
            unsuccessfulUpdateOfCharges={(error)=>props.unsuccessfulUpdateOfCharges(error)}
            bill_id = {props.service_order.vendor_supplementary_service_order_bill.supp_service_order_bill.id}
            service_order_id={props.service_order.id}
            payments = {props.service_order.vendor_supplementary_service_order_bill.supp_service_order_bill.service_provider_receipts }
            onActionButtonClick={(action)=>props.onActionButtonClick(action)}
            canManipulateCharges ={props.login_details.is_shipx_customer_login || showButtonsForCustomer || showButtonsForVendor}
            />
            </IfAuthorized>
          ) : (<IfAuthorized privileges={["view_procurement_charges", "edit_procurement_service_order_charges"]} displayForNotAuthorized={DisplayForNotAuthorizedNull}><NoBill bill_for="Vendor"/></IfAuthorized>)
          }
        </div>
        <br/>
        <CardDeck>
          <NotesDeck notes={props.service_order.notes}/>
        </CardDeck>
        <br/>
        <CardDeck>
        {
          props.events.length > 0 ? (
          <EventsDeck onEventClick={(event)=>props.onEventClick(event)} events={props.events} service_order_facility_name={props.service_order.facility_name} /> ): null
        }
        </CardDeck>
        <br/>
        <CardDeck>
        {
          props.attachments && props.attachments.length > 0 ? 
          (<AttachmentsDeck attachments={props.attachments} onDeleteAttachment={(id)=>props.onDeleteAttachmentClick(id)} /> ): null
        }
        </CardDeck>
        <CardDeck>
        {
          props.tasks.length > 0 ? (
          <TasksDeck onTaskClick={(task)=>props.onTaskClick(task)} tasks={props.tasks} service_order_facility_name={props.service_order.facility_name} /> ): null
        }
        </CardDeck>
 
      </Card.Body>
    </Card>

  );
}

const NotesDeck = (props)=>{
  var Card = ReactBootstrap.Card;
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;
  var Collapse = ReactBootstrap.Collapse;

  const [open, setOpen] = React.useState(false);
  const showClassName="fa fa-chevron-down";
  const hideClassName="fa fa-chevron-up"

  return(
    <Card>
      <Card.Header>
          <Row >
            <Col sm={4}>
             <b>{"Notes"}</b>
            </Col>
            <Col sm={{ span: 1, offset: 7}}>
              <i className={!open? showClassName: hideClassName} aria-controls="example-collapse-text"
                  aria-expanded={open} 
                  onClick={() => setOpen(!open)} />
            </Col>
          </Row>
      </Card.Header>
      <Collapse in={open}>
        <div>
          <Card.Body>
            {props.notes}
          </Card.Body>
        </div>
      </Collapse>

    </Card>);
}


const TasksDeck = (props) =>{
  var Card = ReactBootstrap.Card;
  var tasks =[];
  var Button = ReactBootstrap.Button;
  var Collapse = ReactBootstrap.Collapse;
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;
  const [open, setOpen] = React.useState(false);
  const [showMore, setShowMore] = React.useState(!props.tasks.length > 10);
  var convertedString = '';
  props.tasks.map((task)=>
      tasks.push({id:task.task.id,
                 task_type_name: task.task.task_type_name,
                 task_facility: task.task.task_facility,
                 created_at: convertDateString(new Date(task.task.created_at)),
                 status: task.task.status,
                 execution_status: task.task.execution_status,
                 closed_at: task.task.closed_at
                }));
  const showClassName="fa fa-chevron-down";
  const hideClassName="fa fa-chevron-up"
  var top10Tasks = !showMore? tasks.slice(0,10) : tasks;

  return(
    <Card>
        <Card.Header>
          <Row >
            <Col sm={4}>
             <b>{"Tasks"}</b>
            </Col>
             <Col sm={{ span: 1, offset: 7}}>
                <i className={!open? showClassName: hideClassName} aria-controls="example-collapse-text"
                  aria-expanded={open}
                  onClick={() => setOpen(!open)} />
              </Col>
          </Row>
        </Card.Header>
        <Collapse in={open}>
        <div>
          <Card.Body>
            <SXTable striped responsive >
             <thead>
               <tr>
                <th sm="3" > Task ID </th>
                <th sm="3" > Task Type </th>
                <th sm="2" > Facility </th>
                <th sm="1" > Requested at</th>
                <th sm="1" > Status </th>
                <th sm="1" > Execution status </th>
                <th sm="1" > Completed at </th>
                </tr>
             </thead>
             <tbody>
                  {
                    top10Tasks.map((task) =>
                    (<tr key={task.id}>
                    <td><Button id="so_task_id" variant="link" style={{color:'#B4593D'}} onClick={(e)=>props.onTaskClick(task)}>{task.id} </Button></td>
                    <td>{task.task_type_name}</td>
                    <td>{task.task_facility}</td>
                    <td>{task.created_at}</td>
                    <td>{task.status}</td>
                    <td>{task.execution_status}</td>
                    <td>{task.closed_at}</td>
                  </tr>)
                  )}
             </tbody>
            </SXTable>
            {
              props.tasks.length > 10 ? (
              <Row className="no-pad">
                <Col sm ={{span:1, offset:11}}>
                  <Button variant="link" onClick={()=>setShowMore(!showMore)} >{!showMore? "More": "Hide"} </Button>
                </Col>
              </Row> ): (null)
          }
          </Card.Body>
          </div>
        </Collapse>
    </Card>
  );
}
const EventsDeck = (props) =>{
  var Card = ReactBootstrap.Card;
  var events =[];
  var Button = ReactBootstrap.Button;
  var Collapse = ReactBootstrap.Collapse;
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;
  const [open, setOpen] = React.useState(false);
  const [showMore, setShowMore] = React.useState(!props.events.length > 10);
  var convertedString = '';
  props.events.map((event)=>
      events.push({id:event.event.id, 
                 eventable_id: event.event.eventable_id,
                 eventable_type: event.event.eventable_type,
                 event_type: event.event.event_type.toLowerCase().charAt(0).toUpperCase()+event.event.event_type.toLowerCase().slice(1), 
                 description: event.event.description ? event.event.description.replace(/<br\s*\/?>/g, "\r\n"):'',
                 facility_name: event.event.location, 
                 occurred_at: convertDateString(new Date(event.event.occurred_at)),
                 recorded_at: convertDateString(new Date(event.event.recorded_at)),
                 recorded_by: event.event.recorded_by,
                 reported_by: event.event.reported
                }));
  const showClassName="fa fa-chevron-down";
  const hideClassName="fa fa-chevron-up"
  var top10Events = !showMore? events.slice(0,10) : events;
  
  return(
    <Card>
        <Card.Header>
          <Row >
            <Col sm={4}>
             <b>{"Events"}</b>
            </Col>
             <Col sm={{ span: 1, offset: 7}}>
                <i className={!open? showClassName: hideClassName} aria-controls="example-collapse-text"
                  aria-expanded={open} 
                  onClick={() => setOpen(!open)} />
          
              </Col>
          </Row>
        </Card.Header>
        <Collapse in={open}>
        <div>
          <Card.Body>
            <SXTable striped responsive >
             <thead>
               <tr>
                <th sm="3" > Type </th>
                <th sm="3" > Notes </th>
                <th sm="2" > Location </th>
                <th sm="1" > Event Time </th>
                <th sm="1" > Recorded at </th>
                <th sm="1" > Reported By </th>
                <th sm="1" > Recorded By </th>
                </tr>
             </thead>
             <tbody>
                  {
                    top10Events.map((event) => 
                    (<tr key={event.id}>
                    <td><Button id="so_event_type" variant="link" style={{color:'#B4593D'}} onClick={(e)=>props.onEventClick(event)}>{event.event_type} </Button></td>
                    <td>{event.description? event.description.split(/[\r\n]+/).map((line, index) => <div key={index}>{line}</div>):''}</td>
                    <td>{event.facility_name}</td>
                    <td>{event.occurred_at}</td>
                    <td>{event.recorded_at}</td>
                    <td>{event.reported_by}</td>
                    <td>{event.recorded_by}</td>
                  </tr>)
                  )}
             </tbody>
            </SXTable>
            {
              props.events.length > 10 ? (
              <Row className="no-pad">
                <Col sm ={{span:1, offset:11}}>
                  <Button variant="link" onClick={()=>setShowMore(!showMore)} >{!showMore? "More": "Hide"} </Button>
                </Col>
              </Row> ): (null)
          }
          </Card.Body>
          </div>
        </Collapse>
    </Card>
  );
}
const AttachmentsDeck = (props) =>{
 
  var Card = ReactBootstrap.Card;
  var attachments =[];
  var Button = ReactBootstrap.Button;
  var Collapse = ReactBootstrap.Collapse;
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;
  const [open, setOpen] = React.useState(false);
  var convertedString = '';
  
  const showClassName="fa fa-chevron-down";
  const hideClassName="fa fa-chevron-up"
  
  return(
    <Card>
        <Card.Header>
          <Row >
            <Col sm={4}>
             <b>{"Attached Documents"}</b>
            </Col>
             <Col sm={{ span: 1, offset: 7}}>
                <i className={!open? showClassName: hideClassName} aria-controls="example-collapse-text"
                  aria-expanded={open} 
                  onClick={() => setOpen(!open)} />
          
              </Col>
          </Row>
        </Card.Header>
        <Collapse in={open}>
        <div>
          <Card.Body className="attachments">
            <table className="invisible_table main_table table-responsive" id="main_table">
              <thead/>
              <tbody>
              <tr>
              {
                props.attachments.map((attachment)=>
                  (
                    <td key={attachment.attachment.id}>
                      <a href={attachment.attachment.document_url} ><img src={attachment.attachment.thumbnail_uri} id = 'attachment' className ='img-rounded' title ={"Attached by -"+attachment.attachment.created_by + "["+showDateTimeString(new Date(attachment.attachment.created_at))+"]"} /></a><br/>
                      {attachment.attachment.document_type? titleize(attachment.attachment.document_type):""}
                      {attachment.attachment.is_verified ? (<i className="fa fa-check tipsy_tag" id = {attachment.attachment.id+'_verified_by'} title ={"Verified by -"+attachment.attachment.verified_by } style={{"color": "green"}}></i>): (attachment.attachment.verifiable? (<i className="fa fa-exclamation tipsy_tag" title="Not verified" style={{"color": "orange"}} id={attachment.attachment.id+'_not_verified_by'}/>): null)}
                      <a href={attachment.attachment.document_url} download><i className="fa fa-download tipsy_tag mx-1" id={attachment.attachment.id+'_download'} title="Download this attachment" alt="Download" style={{"color": "blue"}}></i></a>
                      {attachment.attachment.can_user_delete_attachment? (<i className="far fa-trash-alt mx-1" title="Delete the attachment" alt="Delete" onClick={(e)=> props.onDeleteAttachment(attachment.attachment.id)}></i>) : null}
                    </td>
                  )
                )
              }
              </tr>
              </tbody>
             
            </table>
          </Card.Body>
          </div>
        </Collapse>
    </Card>
  );
}




const AddTaskButtons = (props)=>{
  const actionButtonList = props.taskButtonList;
  var Button = ReactBootstrap.Button;
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;
  return(
    <div className="actionButtons float-right pr-5">
    <Row>
    
    {
      actionButtonList.map((button, index)=>(button.show == true? (
        button.privileges ? 
        ( 
          <IfAuthorized key={"privilege_for_"+button.key} 
            privileges={button.privileges} 
            displayForNotAuthorized={DisplayForNotAuthorizedNull} >
            <div key={button.key} className="no-pad"> 
              <Col className="px-2" >
                {
                  button.image ?
                  ( <img src={button.src}
                    id = {button.key} 
                    className ={button.className}
                    title ={button.title}
                    onClick={(id)=>props.onActionButtonClick( button.action)} />
                  ): 
                  (
                    <SXActionButton 
                    className={button.className} 
                    title={button.title} 
                    onActionButtonClick={(action)=>props.onActionButtonClick(action)}
                    action={button.action} />
                  )
                }
              </Col>
            </div>
          </IfAuthorized>
        )
        : 
        (
          <div key={button.key} className="no-pad">
            <Col className="px-2">
              <SXActionButton  className={button.className} title={button.title} aria-hidden="true" onActionButtonClick={(action)=>props.onActionButtonClick(action)} action={button.action} />
            </Col>
          </div>
        ))
      :null
      )
      )
    }
   
    </Row></div>
    );
}
const NoBill = (props)=> {
  var Card = ReactBootstrap.Card;
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;
  var bill_for = props.bill_for;
  return(
          <Card>
              <Card.Header style={{height: '45px'}}>
              <Row >
                <Col >
                  <b>{bill_for} Bill: </b> &nbsp;Not Available
                </Col>
              </Row>
            </Card.Header>
          </Card>
    );
}
