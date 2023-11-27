const OverlayTrigger = ReactBootstrap.OverlayTrigger;
const Tooltip = ReactBootstrap.Tooltip;
const Spinner = ReactBootstrap.Spinner;
const CardDeck = ReactBootstrap.CardDeck;
const Card = ReactBootstrap.Card;
const Table   = ReactBootstrap.Table;
const Form   = ReactBootstrap.Form;
const Alert   = ReactBootstrap.Alert;
const Modal   = ReactBootstrap.Modal;
const Popover = ReactBootstrap.Popover;

class OperatorWorkspace extends React.Component {
	constructor(props) {
    super(props);
    this.state = {};
    this.state.operator_id = this.props.operator_id;
    this.state.go_back_to = window.location.href.replace(/(\/(ct)|$).*/, "/ct/operator_dashboard_v2");
  }

  handleGoBack(){
    javascript:location.href = this.state.go_back_to;
  };

	render() {
    return (
      <div> 
      	<h2>Operator Workspace&nbsp;
        <OverlayTrigger key='top' placement='top' overlay={<Tooltip id={`tooltip-top`}>Go Back to Dashboard</Tooltip>}>
          <i className="fa fa-reply" onClick={this.handleGoBack.bind(this)} style={{"color": "blue", "cursor": "pointer"}}/>
        </OverlayTrigger></h2>
        <OperatorWorkspaceCountList operator_id={this.props.operator_id}/><br/>
      </div>
    );
  }
}

class OperatorWorkspaceCountList extends React.Component {
  constructor(props) {
    super(props);
    this.state = {};
    this.state.operator_id = this.props.operator_id;
    this.state.open_task_count = null;
    this.state.completed_task_count = null;
    this.state.task_status = [];
    this.state.delivery_status = [];
    this.state.open_delivery_status = [];
    this.state.tracking_status = [];
    this.state.locations = [];
    this.state.ba = [];
    this.state.trip_event_types = [];
    this.state.trip_delay_reasons = [];
    this.state.lr_event_types = [];
    this.state.lr_delay_reasons = [];
    this.state.tasks = null;
    this.state.page = 1;
    this.state.is_loading = false;
    this.state.reached_bottom = false;
  }

  componentDidMount(){
    main_self = this;
    event.preventDefault();
    request = {url: "/uiapi/ct/operators/" + this.props.operator_id + "/filter_data", method: "GET", id: "filter_data"};
    fetchData = new FetchData(request);
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
          body = response.body
          body["tracking_status"] = body.open_delivery_status;
          main_self.setState(response.body);
        }else{
          alertify.alert('Criteria Workspace', response.body.message || 'Unable to fetch Criteria');
          main_self.setState({tasks: []});
       }
     })
     .catch(error => {
       console.log(error);
     });

     $(window).scroll(function() {
     if((($(window).scrollTop() + $(window).height() + 25) >= $(document).height()) && !main_self.state.reached_bottom && !main_self.state.is_loading) {
        main_self.setState({is_loading: true, reached_bottom: false})
        task_status = $('#task_status option:selected').val();
        delivery_status = $('#delivery_status option:selected').val();
        _location = $('#location option:selected').val();
        ba = $('#ba option:selected').val();
        request = {url: "/uiapi/ct/operators/" + main_self.props.operator_id + "/filter_data?task_status=" + task_status + '&delivery_status=' + delivery_status + '&location=' + _location + '&ba=' + ba + '&page=' + (main_self.state.page + 1), method: "GET", id: "filter_data_by_scroll"};
        fetchData = new FetchData(request);
        fetchData.execute()
        .then(response => {
          return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
        })
        .then(response => {
          if(response.ok) {
            tasks = (main_self.state.tasks || []).concat(response.body.tasks)
            tasks = tasks.filter(function(item, pos){return tasks.indexOf(item)== pos; });
            main_self.setState({tasks: tasks, is_loading: false, page: main_self.state.page + 1, reached_bottom: response.body.tasks.length == 0});
          }else{
            alertify.alert('Fetch Tasks', response.body.message || 'Unable to fetch tasks');
          }
        })
        .catch(error => {
          console.log(error);
        });
      }
    });
  }

  handleTaskStatusFilter(){
    if($('#task_status option:selected').val() == 'open'){
      main_self.setState({tracking_status: main_self.state.open_delivery_status});
    }else{
      main_self.setState({tracking_status: main_self.state.delivery_status});
    }
    this.handleFilter()
  }

  handleFilter(){
    count_list = this;
    this.setState({tasks: null, reached_bottom: false});
    task_status = $('#task_status option:selected').val();
    delivery_status = $('#delivery_status option:selected').val();
    _location = $('#location option:selected').val();
    ba = $('#ba option:selected').val();
    event.preventDefault();
    request = {url: "/uiapi/ct/operators/" + this.props.operator_id + "/filter_data?task_status=" + task_status + '&delivery_status=' + delivery_status + '&location=' + _location + '&ba=' + ba, method: "GET", id: "filter_data"};
    fetchData = new FetchData(request);
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
          count_list.setState(response.body);
          count_list.setState({reached_bottom: response.body.tasks.length == 0, page: 1});
        }else{
          alertify.alert('Criteria Workspace', response.body.message || 'Unable to fetch Criteria');
       }
     })
     .catch(error => {
       console.log(error);
     });
  }

  handleTaskCompletion(task_id, sub_task_id=null){
    if(!sub_task_id){
      tasks = $.grep(this.state.tasks, function(task){ return task.task_id != task_id; });
    }else{
      task = this.state.tasks.find(function(task){return task.task_id == task_id;});
      if(task && task.sub_task_id){
        tasks = $.grep(this.state.tasks, function(task){ return task.sub_task_id != sub_task_id; });
      } else {
        tasks = $.map(this.state.tasks, function(task){ 
          if(task.task_id == task_id){
            task.sub_tasks = $.grep(task.sub_tasks, function(sub_task){ return sub_task.sub_task_id != sub_task_id; });
          }
          return task;
        });
      }
    }
    this.setState({tasks: null});
    this.setState({tasks: tasks, open_task_count: this.state.open_task_count - 1, completed_task_count: this.state.completed_task_count + 1});
  }

	render() {
  	if(this.state.open_task_count == null){
      return (
        <React.Fragment>
          <center><Spinner animation="border" /></center>
        </React.Fragment>
      );
  	}else{
	    return (
        <div style={{"maxWidth": '75%'}}>
  	      <CardDeck>
  				  <Card border="secondary" style={{ "maxWidth": '15rem' }}>
  				    <Card.Body>
                <div className="row">
                  <div className="col-8"><b>Assigned</b></div>
                  <div className="col-4">{this.state.open_task_count + this.state.completed_task_count}</div>
                </div>
                <div className="row">
                  <div className="col-8"><b>Open</b></div>
                  <div className="col-4">{this.state.open_task_count}</div>
                </div>
                <div className="row">
                  <div className="col-8"><b>Closed</b></div>
                  <div className="col-4">{this.state.completed_task_count}</div>
                </div>
  				    </Card.Body>
  				  </Card>
  				  <Card border="secondary">
  				    <Card.Body>
                <div className="primary full_width">
    				      <div className="row">
                    <div className="col-5"><b>Task Status</b></div>
                    <div className="col-6"><Chosen id="task_status" items={this.state.task_status}  onChange={this.handleTaskStatusFilter.bind(this)} width="90%"/></div>
                    <div className="col-1"/>
                  </div><br/>
                  <div className="row">
                    <div className="col-5"><b>Tracking Status</b></div>
                    <div className="col-6"><Chosen id="delivery_status" items={this.state.tracking_status}  onChange={this.handleFilter.bind(this)} width="90%"/></div>
                    <div className="col-1"/>
                  </div>
                </div>
                <div className="secondary full_width">
                  <div className="row">
                    <div className="col-5"><b>Location</b></div>
                    <div className="col-6"><Chosen id="location" items={this.state.locations}  onChange={this.handleFilter.bind(this)} width="90%"/></div>
                    <div className="col-1"/>
                  </div><br/>
                  <div className="row">
                    <div className="col-5"><b>BA</b></div>
                    <div className="col-6"><Chosen id="ba" items={this.state.ba}  onChange={this.handleFilter.bind(this)} width="90%"/></div>
                    <div className="col-1"/>
                  </div>
                </div>
  				    </Card.Body>
  				  </Card>
  				</CardDeck><br/>
          <OperatorWorkspaceList operator_id={this.props.operator_id} tasks={this.state.tasks} trip_event_types={this.state.trip_event_types} trip_delay_reasons={this.state.trip_delay_reasons} lr_event_types={this.state.lr_event_types} lr_delay_reasons={this.state.lr_delay_reasons} handleTaskCompletion={this.handleTaskCompletion.bind(this)} is_loading={this.state.is_loading} reached_bottom={this.state.reached_bottom}/>
        </div>
	    );
	  }
  }
}


class OperatorWorkspaceList extends React.Component {
  constructor(props) {
    super(props);
    this.state = {};
    this.state.tasks = this.props.tasks;
    this.state.operator_id = this.props.operator_id;
    this.state.trip_event_types = this.props.trip_event_types;
    this.state.trip_delay_reasons = this.props.trip_delay_reasons;
    this.state.lr_event_types = this.props.lr_event_types;
    this.state.lr_delay_reasons = this.props.lr_delay_reasons;
  }
  
  render() {
    list = this;
    if(this.props.tasks == null){
      var tasks = (
        <React.Fragment>
          <tr><td colSpan='20'><center><Spinner animation="border" /></center></td></tr>
        </React.Fragment>
      );
    }else{
      var tasks = $.map(this.props.tasks, function(task, index) {
        sub_tasks_size = (task.sub_tasks || []).length
        if(sub_tasks_size > 0){
          return (
            <React.Fragment key={index}>
              <tr>
                <VehicleLevelTask operator_id={list.props.operator_id} task={task} sub_tasks_size={sub_tasks_size} trip_event_types={list.state.trip_event_types} trip_delay_reasons={list.state.trip_delay_reasons} handleTaskCompletion={list.props.handleTaskCompletion.bind(list)}/>
                <LrLevelTask operator_id={list.props.operator_id} sub_task={task.sub_tasks[0]} lr_event_types={list.state.lr_event_types} lr_delay_reasons={list.state.lr_delay_reasons} handleTaskCompletion={list.props.handleTaskCompletion.bind(list)}/>
              </tr>
              {$.map(task.sub_tasks.slice(1), function(sub_task, index) {
                return (<tr key={sub_task.sub_task_id}><LrLevelTask operator_id={list.props.operator_id} sub_task={sub_task} lr_event_types={list.state.lr_event_types} lr_delay_reasons={list.state.lr_delay_reasons} handleTaskCompletion={list.props.handleTaskCompletion.bind(list)}/></tr>)
              })}
            </React.Fragment>
          )
        } else if(task.trip_id){
          return (<tr key={index}><VehicleLevelTask operator_id={list.props.operator_id} task={task} sub_tasks_size={-1}  trip_event_types={list.state.trip_event_types} trip_delay_reasons={list.state.trip_delay_reasons} handleTaskCompletion={list.props.handleTaskCompletion.bind(list)}/><td colSpan='11'/></tr>)
        } else {
          return (
            <tr key={index}>
              <VehicleLevelTask operator_id={list.props.operator_id} task={task} sub_tasks_size={-1} trip_event_types={list.state.trip_event_types} trip_delay_reasons={list.state.trip_delay_reasons} handleTaskCompletion={list.props.handleTaskCompletion.bind(list)}/>
              <LrLevelTask operator_id={list.props.operator_id} sub_task={task} lr_event_types={list.state.lr_event_types} lr_delay_reasons={list.state.lr_delay_reasons} handleTaskCompletion={list.props.handleTaskCompletion.bind(list)}/>
            </tr>
          )
        }
      });
    }
    return (
        <Table hover size="sm" className={this.props.className}>
          <thead>
            <tr>
              <th>Vehicle#</th>
              <th>Trip/Lr#</th>
              <th>Vehicle-Event Type /Date</th>
              <th>Location</th>
              <th>Delay Reason /Comments</th>
              <th>Vehicle-Action</th>
              <th>LR#</th>
              <th>LR date</th>
              <th>Consignor /Origin</th>
              <th>Consignee /Destination</th>
              <th>Current Status</th>
              <th>ETA</th>
              <th>Current ETA/System</th>
              <th>LR-Event Type /Date</th>
              <th>Delivery Delay reason</th>
              <th>Status</th>
              <th>LR-Action</th>
            </tr>
          </thead>
          <tbody>{tasks}</tbody>
          {this.props.is_loading ? (
            <tfoot>
              <tr><td colSpan='20'><center><h2>Loading </h2><Spinner animation="border" /></center></td></tr>
            </tfoot>
          )
          : this.props.reached_bottom ? 
            (<tfoot>
              <tr><td colSpan='20'><center>End of the List</center></td></tr>
            </tfoot>)
            : (<React.Fragment/>)}
        </Table>
    );
  }
}

class VehicleLevelTask extends React.Component {
  constructor(props) {
    super(props);
    this.state = {};
    this.state.operator_id = this.props.operator_id;
    this.state.task_id = this.props.task.task_id;
    this.state.trip_event_types = this.props.trip_event_types;
    this.state.trip_delay_reasons = this.props.trip_delay_reasons;
    this.state.event_type = null;
    this.state.event_location = null;
    this.state.occurred_at = null;
    this.state.delay_reason = null;
    this.state.notes = '';
    this.state.showCaller = false;
    this.state.CantConnect = false;
    this.state.showEvents = false;
    this.state.events = null;
  }

  onSubmit(){
    event.preventDefault();
    if(!this.validate_event()){return false}
    reason = this.state.delay_reason;
    reason = $.grep(this.state.trip_delay_reasons, function(e){ return e.value == reason; })[0];
    notes  = reason ? (reason["label"].split(" (")[0] +" - " + this.state.notes) : this.state.notes;
    if(notes.length < 255 || window.confirm('Delay Comments exceeds limit of 255 characters. Only the text below will be saved"'+ notes.substring(0, 254) + '"')){
      var _element = event.target;
      $(_element).attr('class', 'fa fa-spinner fa-pulse fa-2x fa-fw');
      request = {url: "/uiapi/ct/tasks/" + this.props.task.task_id + "/create_event?operator_assignment_id=" + this.state.operator_id, method: "POST", id: "create_event_for_ct"};
      request.body = {sub_task_id: this.props.task.sub_task_id, event_type: this.state.event_type, event_location: this.state.event_location, event_date: this.state.occurred_at || new Date().toUTCString(), notes: notes};
      fetchData = new FetchData(request);
      fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
            this.props.handleTaskCompletion(response.body.task_id, response.body.sub_task_id);
            alertify.success(response.body.message);
          }else{
            $(_element).attr('class', 'fa fa-check fa-2x');
            alertify.alert('Task Completion', response.body.message || 'Unable to complete task');
         }
       })
       .catch(error => {
         console.log(error);
       });
    }
  }

  validate_event(){
    if(!this.state.event_type){
      alertify.alert('Create Event', 'Invalid Vehicle-Event Type');
      return false;
    }else if(this.state.event_type == 'In-transit' && (!this.state.event_location || !this.state.event_location.includes(', '))){
      alertify.alert('Create Event', 'Invalid Location');
      return false;
    }else if(((new Date(this.props.task.current_eta)) < (new Date(this.state.occurred_at) || new Date())) && !this.state.delay_reason){
      alertify.alert('Create Event', 'Please select Delay reason');
      return false;
    }else{
      return true;
    }
  }

  connectCall(){
    this.setState({showCaller: true, CantConnect: false})
    request = {url: "/uiapi/ct/tasks/" + this.props.task.task_id + "/connect_call?operator_assignment_id=" + this.state.operator_id + '&driver_no=' + this.props.task.driver_mobile, method: "GET", id: "connect_call"};
    fetchData = new FetchData(request);
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
          this.setState({showCaller: false})
        }else{
          this.setState({showCaller: true, CantConnect: true})
          console.log('Calling', response.body.message || 'Unable to call');
       }
     })
     .catch(error => {
       console.log(error);
     });
  }

  onAlertDismiss(e){
    this.setState({showCaller: false})
  }

  fetchEvents(){
    request = {url: "/uiapi/ct/tasks/" + this.state.task_id + "/fetch_events?operator_assignment_id=" + this.state.operator_id, method: "GET", id: "fetch_events_for_ct"};
    fetchData = new FetchData(request);
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
          this.setState({events: response.body.events, showEvents: true})
        }else{
          this.setState({events: null})
          console.log('Events', response.body.message || 'Unable to fetch events');
       }
     })
     .catch(error => {
       console.log(error);
     });
  }

  onEventAlertDismiss(e){
    this.setState({showEvents: false})
  }

  handleEventType(e){
    this.setState({event_type: e.value});
  }

  handleEventLocation(e){
    this.setState({event_location: e.target.value});
  }

  handleEventDate(e){
    this.setState({occurred_at: e.target.value});
  }

  handleEventDelayReason(e){
    this.setState({delay_reason: e.value});
  }

  handleEventNotes(e){
    this.setState({notes: e.target.value});
  }

  render() {
    return(
      <React.Fragment>
        <td rowSpan={this.props.sub_tasks_size}>
          {this.props.task.vehicle_registration}
          {(this.props.task.actual_service_provider_name != null) ? (" ( " + this.props.task.actual_service_provider_name +" / " + (this.props.task.driver_name || "") + " )") : ""}
          {this.props.task.status != 'closed' && this.props.task.driver_mobile ? (
            <React.Fragment>
              <br/>
              <a onClick={this.connectCall.bind(this)}><OverlayTrigger key='top' placement='top' overlay={<Tooltip id={`tooltip-top`}>Call :- {this.props.task.driver_mobile}</Tooltip>}><i className="fa fa-phone fa-2x"></i></OverlayTrigger></a>
            </React.Fragment>
            ) : ("")}
        </td>
        <td rowSpan={this.props.sub_tasks_size}>
          {this.props.task.trip_id ? (
            <React.Fragment>
              <a href={"/manifests/"+this.props.task.trip_id} data-popup="true" target="_blank">{this.props.task.trip_number }</a>
              {this.props.task.lane_name != null ? (" ( " + this.props.task.lane_name + " ) ") : ""}            
            </React.Fragment>
          ) : (
            <a href={"/consignments/"+this.props.task.lr_id} data-popup="true" target="_blank">{this.props.task.consignment_number }</a>
          )}
        </td>
        {this.props.task.status != 'closed' ? (
          <React.Fragment>
            <td rowSpan={this.props.sub_tasks_size}>
              <Chosen width='175px' id={"event_type_"+this.props.task.task_id} items={this.state.trip_event_types} onChange={this.handleEventType.bind(this)}/><br/><br/>
              <DatePicker width='175px' endAt={new Date().toString()} showTime='true' id={"event_time_"+ this.props.task.task_id} onChange={this.handleEventDate.bind(this)}/>
            </td>
            <td rowSpan={this.props.sub_tasks_size}><Form.Control placeholder="City" data-autocomplete="/auto_completes/city_with_state" id={"event_location_"+this.props.task.task_id} type="text" className="ui-autocomplete-input" autoComplete="off" style={{width: '175px'}} onBlur={this.handleEventLocation.bind(this)}/></td>
            <td rowSpan={this.props.sub_tasks_size}>
              <Chosen width='175px' id={"event_delay_reason_"+ this.props.task.task_id} items={this.state.trip_delay_reasons} onChange={this.handleEventDelayReason.bind(this)}/><br/><br/>
              <textarea className="form-control" width='175px' id={"event_notes_"+ this.props.task.task_id} placeholder="Delay Comments" onChange={this.handleEventNotes.bind(this)}></textarea>
            </td>
            <td rowSpan={this.props.sub_tasks_size} id={"task_"+this.props.task.task_id}>
              <a onClick={this.onSubmit.bind(this)}><OverlayTrigger key='top' placement='top' overlay={<Tooltip id={`tooltip-top`}>Save</Tooltip>}><i className="fa fa-check fa-2x"></i></OverlayTrigger></a>
              {this.props.task.trackable_type != "Company" ?
              (<a href={window.location.href.replace(/(\/(ct)|$).*/, "/ct/tasks/" + this.props.task.task_id + "/map_view?sub_task_id=" + this.props.task.sub_task_id)} data-popup="true" target="_blank"><OverlayTrigger key='top' placement='top' overlay={<Tooltip id={`tooltip-top`}>Map</Tooltip>}><i className="fa fa-map-marker-alt fa-2x"></i></OverlayTrigger></a>) : ''}
              <a onClick={this.fetchEvents.bind(this)}><i className="fa fa-comments fa-2x"></i></a>
              <EventsModel showAlert={this.state.showEvents} title="Alert" handleDismiss={(e)=> this.onEventAlertDismiss(e)} task={this.props.task} events={this.state.events}/>
              <CallingModel showAlert={this.state.showCaller} title="Alert" handleDismiss={(e)=> this.onAlertDismiss(e)} task={this.props.task} CantConnect={this.state.CantConnect}/>
            </td> 
          </React.Fragment>
        ) : (
          <React.Fragment>
            <td rowSpan={this.props.sub_tasks_size}>{this.props.task.last_event_type} {this.props.task.last_intransit_date_time}</td>
            <td rowSpan={this.props.sub_tasks_size}>{this.props.task.last_intransit_location}</td>
            <td rowSpan={this.props.sub_tasks_size}>{this.props.task.last_event_delay_reason} {this.props.task.last_event_notes}</td>
            <td rowSpan={this.props.sub_tasks_size}/>
          </React.Fragment>
        )}
      </React.Fragment>
    );
  }
}

class LrLevelTask extends React.Component {
  constructor(props) {
    super(props);
    this.state = {};
    this.state.task_id = this.props.sub_task.task_id;
    this.state.sub_task_id = this.props.sub_task.sub_task_id;
    this.state.operator_id = this.props.operator_id;
    this.state.lr_event_types = this.props.lr_event_types;
    this.state.lr_delay_reasons = this.props.lr_delay_reasons;
    this.state.event_type = null;
    this.state.event_location = null;
    this.state.occurred_at = null;
    this.state.delay_reason = null;
    this.state.notes = '';
  }

  onSubmit(){
    event.preventDefault();
    if(!this.validate_event()){return false}
    if(this.state.event_type == 'Delivery'){
      delay_reason_id = this.state.delay_reason;
      notes = this.state.notes;
    }else{
      delay_reason_id = null;
      reason = this.state.delay_reason;
      reason = $.grep(this.state.lr_delay_reasons, function(e){ return e.value == reason; })[0];
      notes  = reason ? (reason["label"].split(" (")[0] + " - " + this.state.notes) : this.state.notes
    }
    var _element = event.target;
    $(_element).attr('class', 'fa fa-spinner fa-pulse fa-2x fa-fw');
    request = {url: "/uiapi/ct/tasks/" + this.state.task_id + "/create_event?operator_assignment_id=" + this.state.operator_id, method: "POST", id: "create_event_for_ct"};
    request.body = {sub_task_id: this.state.sub_task_id, event_type: this.state.event_type, event_date: this.state.occurred_at || new Date().toUTCString(), notes: notes, reason_for_delay_code_id: delay_reason_id};
    fetchData = new FetchData(request);
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
          this.props.handleTaskCompletion(response.body.task_id, response.body.sub_task_id);
          alertify.success(response.body.message);
        }else{
          $(_element).attr('class', 'fa fa-check fa-2x');
          alertify.alert('Task Completion', response.body.message || 'Unable to complete task');
       }
     })
     .catch(error => {
       console.log(error);
     });
  }

  validate_event(){
    if(!this.state.event_type){
      alertify.alert('Create Event', 'Invalid Lr-Event Type');
      return false;
    }else if(!this.state.delay_reason && this.props.sub_task.original_eta && (this.state.event_type == 'Delivery' ? ((new Date(this.props.sub_task.original_eta)) < (new Date(this.state.occurred_at))) : ((new Date(this.props.sub_task.original_eta)) < (new Date(this.props.sub_task.current_eta))))){
      alertify.alert('Create Event', 'Please select Delay reason');
      return false;
    }else{
      return true;
    }
  }

  handleEventType(e){
    this.setState({event_type: e.value});
    this.getSnapshotBeforeUpdate();
  }

  handleEventDate(e){
    this.setState({occurred_at: e.target.value});
    this.getSnapshotBeforeUpdate();
  }

  handleEventDelayReason(e){
    this.setState({delay_reason: e.value});
    this.getSnapshotBeforeUpdate();
  }

  render() {
    return (
      <React.Fragment>
        <td><a href={"/consignments/"+this.props.sub_task.lr_id} data-popup="true" target="_blank">{this.props.sub_task.consignment_number}</a></td>
        <td>{this.props.sub_task.lr_date}</td>
        <td>{this.props.sub_task.consignor_company_name} {this.props.sub_task.origin_city}</td>
        <td>{this.props.sub_task.consignee_company_name} {this.props.sub_task.destination_city}</td>
        <td>{this.props.sub_task.tracking_status}</td>
        <td>{this.props.sub_task.original_eta}</td>
        <td>{this.props.sub_task.current_eta} {this.props.sub_task.is_delay ? <span style={{color:'red'}}>- Delayed</span> : ''}</td>
        {this.props.sub_task.status.toLocaleLowerCase() != 'closed' ? (
          <React.Fragment>
            <td>
              <Chosen width='175px' id={"lr_event_type"+this.props.sub_task.sub_task_id} items={this.state.lr_event_types} onChange={this.handleEventType.bind(this)}/><br/><br/>
              <DatePicker width='175px' endAt={new Date().toString()} showTime='true' id={"lr_event_time_"+ (this.props.sub_task.sub_task_id || (this.props.sub_task.task_id + 10))} onChange={this.handleEventDate.bind(this)} top="50px" left="725px"/>
            </td>
            <td><Chosen id={"lr_delay_reason"+this.props.sub_task.sub_task_id} items={this.state.lr_delay_reasons} onChange={this.handleEventDelayReason.bind(this)}/></td>
            <td>{this.props.sub_task.status}</td>
            <td id={"task_"+this.props.sub_task.sub_task_id}>
              <a onClick={this.onSubmit.bind(this)}><OverlayTrigger key='top' placement='top' overlay={<Tooltip id={`tooltip-top`}>Save</Tooltip>}><i className="fa fa-check fa-2x"></i></OverlayTrigger></a>
            </td>
          </React.Fragment>
        ) : (
          <React.Fragment>
            <td>{this.props.sub_task.last_event_type} {this.props.sub_task.last_intransit_date_time}</td>
            <td>{this.props.sub_task.last_event_delay_reason}</td>
            <td>{this.props.sub_task.status}</td>
            <td></td>
          </React.Fragment>
        )}
      </React.Fragment>
    );
  }
}

function EventsModel(props) {
  if(props.events == null){
    return (
      <Modal centered show={props.showAlert} onHide={props.handleDismiss}>
        <center><Spinner animation="border" /></center>
      </Modal>
    );
  }else{
    var events = $.map(props.events, function(event, index) {
      return (
        <React.Fragment key={index}>
          <tr>
            <td>{event.type}</td>
            <td>{event.notes}</td>
            <td>{event.location}</td>
            <td>{event.occurred_at}</td>
            <td>{event.reported_by}</td>
          </tr>
        </React.Fragment>
      )
    })
    return (
      <React.Fragment>
        <Modal centered show={props.showAlert} onHide={props.handleDismiss}>
          <Modal.Header closeButton><Modal.Title>Events for {props.task.trip_number || props.task.consignment_number}</Modal.Title></Modal.Header>
          <Modal.Body>
            <div className="table-responsive" id="workspace_events_table">
              <Table hover size="sm" className={props.className}>
                <thead>
                  <tr>
                    <th>Event Type</th>
                    <th>Notes</th>
                    <th>Location</th>
                    <th>Event Time</th>
                    <th>Reported by</th>
                  </tr>
                </thead>
                <tbody>{events}</tbody>
              </Table>
            </div>
          </Modal.Body>
        </Modal>
      </React.Fragment>
    );
  }
}

function CallingModel(props) {
  return (
    <React.Fragment>
      <Modal centered show={props.showAlert} onHide={props.handleDismiss}>
        <Modal.Header closeButton><Modal.Title>{props.CantConnect ? "Unable to Connect" : "Calling...."}</Modal.Title></Modal.Header>
        <Modal.Body>
          {props.CantConnect ? (<React.Fragment/>
          ) : (
            <React.Fragment>
              <i className="fa fa-phone fa-2x"></i><img alt="Calling" id="caller" src="/images/react/sound.gif" style={{"padding": "inherit"}}/>
            </React.Fragment>
          )}
          &nbsp;&nbsp;{props.task.driver_mobile} ( {props.task.driver_name} )
        </Modal.Body>
      </Modal>
    </React.Fragment>
  );
}

// <td>
//   {task.sub_task_exists && task.lr_id == null && task.trip_id != null ? (
//     <a onClick={list.handleShowSubTasks.bind(this, task.task_id)} className="collapsed d-block" data-toggle="collapse" href={"#collapse-weight-"+task.task_id} aria-expanded="true" aria-controls="collapse-collapsed" id={"heading-task-"+task.task_id}><OverlayTrigger key='top' placement='top' overlay={<Tooltip id={`tooltip-top`}>See all Lrs</Tooltip>}><i className="fa fa-chevron-down "></i></OverlayTrigger></a>
//   ) : (<React.Fragment/>)}
// </td>


// {task.sub_task_exists && task.lr_id == null && task.trip_id != null ? (
// <tr id={"collapse-weight-"+task.task_id} className="collapse" aria-labelledby={"heading-task-"+task.task_id}>
//   <td colSpan='20'><OperatorWorkspaceSubTasks operator_id={list.state.operator_id} task_id={task.task_id} sub_tasks={list.state.sub_tasks}/></td>
// </tr>
// ) : (<React.Fragment/>)}
