class CtOperatorDashboard extends React.Component {

  constructor(props) {
    super(props);
    this.state = {};
    this.state.shift = this.props.shift;
    this.state.supervisor = this.props.supervisor;
    this.state.account_manager = this.props.account_manager;
    this.state.group = this.props.group;
    this.state.requests = window.location.href;
    this.state.total_tasks= this.props.total_tasks;
    this.state.completed_tasks= this.props.completed_tasks;
    this.state.assigned_tasks= this.props.assigned_tasks;
    this.state.in_progress_tasks= this.props.in_progress_tasks;
    this.state.unfinished_tasks= this.props.unfinished_tasks;
    this.state.data_list= this.props.data_list;
    this.state.logout_path = window.location.href.replace(/(\/(ct)|$).*/, "/ct/logout");
    this.state.upload_path = window.location.href.replace(/(\/(ct)|$).*/, "/file_uploads/new");
    this.state.download_path = window.location.href.replace(/(\/(ct)|$).*/, "/ct/tasks?");
    this.state.operator_id = this.props.operator_id;
    this.state.start_time = this.props.start_time;
    this.state.end_time = this.props.end_time;
    this.state.tracker_path = window.location.href.replace(/(\/(ct)|$).*/, "/ct/operators/" + this.state.operator_id + '/workspace')
  }
  handleLogout(){  
    logout_path = this.state.logout_path
    if( this.state.unfinished_tasks > 0){
      if(window.confirm("You still have unfinished tasks")){
        javascript:location.href = logout_path.concat("?operator_id="+this.state.operator_id);
      }
    }
    else{
      javascript:location.href = logout_path.concat("?operator_id="+this.state.operator_id);
    }
  }
  handleUpload(){
    javascript:location.href =this.state.upload_path.concat("?upload_type=Control+Tower+Task+Upload");
  }
  handleTrack(){
    javascript:location.href = this.state.tracker_path;
  }
  handleDownload(event, status, format){
    request = this.state.download_path;
    var shift_id = this.state.shift ? this.state.shift["shift"].id : null
    var params = {operator_id: this.state.operator_id, shift_id: shift_id, version: "new",
                                     start_time: this.state.start_time, end_time: this.state.end_time, status: status, task_type_id: event.task_type["task_type"].id, 
                                     customer_id: event["customer_id"], format: format}
    params = HashtoParams(params)
    request = request.concat(params)
    loc = window.location.href
    if(format){
      setTimeout(function() { //Start the timer
        javascript:location.href = loc //After 4 second, set render to true
      }.bind(this), event["total_count"] * 3000 )
      javascript:location.href = request
    }
    else{
      javascript:location.href = request
    }


    
    // javascript:location.href = request
  }
  render() {
    return (
      <div>
      <form className="threeCol">
        <div className="primary">
          <p>
            <b>Total tasks</b>: {this.state.total_tasks}<br />
            <b>Not yet started</b>: {this.state.assigned_tasks}<br />
            <b>In-progress</b>: {this.state.in_progress_tasks}<br />
            <b>Completed</b>: {this.state.completed_tasks}
          </p>
        </div>
        <div className="secondary">
          <p>
            <b>Current Shift</b>: {this.state.shift ? this.state.shift["shift"].name : ''}<br />
            <b>Group</b>: {this.state.group != null ? this.state.group["group"].name : ""}<br />
            <b>Account Manager</b>: {this.state.account_manager}<br />
            <b>Supervisor</b>: {this.state.supervisor}
          </p>
        </div>
      </form>
        <span className="button float-right"><button type="submit" onClick={this.handleLogout.bind(this)}>Logout from shift</button></span>
        <span className="button"><button type='submit' onClick={this.handleUpload.bind(this)}>Upload</button></span>
        <span className="button"><button type='submit' onClick={this.handleTrack.bind(this)}>Track</button></span>
        <OperatorDashboardTable className="data zebra" operators={this.state.data_list} handleDownload={(e, status, format) => this.handleDownload(e, status, format)}/>
      </div>
    );
  }
}

class OperatorDashboardTable extends React.Component {
  render() {
    handleDownload = this.props.handleDownload.bind(this)
    var product = this.props.operators.map(function(product, index) {
      if (product._tasks_details.indexOf("") === -1) {
        return;
      }
      return (<OperatorDashboardRow key={index} product={product} handleDownload={handleDownload}/>)
    });
      return (
      <div> 
        <table className={this.props.className}>
          <thead>
            <tr>
              <th>Customer</th>
              <th>Task type</th>
              <th>Total Tasks</th>
              <th>Tasks Complete</th>
              <th>Total Trips/Vehicles</th>
              <th>% Complete</th>
              <th># Tasks not yet started</th>
              <th># Tasks in progress</th>
            </tr>
          </thead>
          <tbody>
            {product}
          </tbody>
        </table>   
      </div>
    );
  }
}

class OperatorDashboardRow extends React.Component {
  render() {
    return (
      <tr>
        <td title={this.props.product._tasks_details} className="tipsy_tag">
          {this.props.product.customer_name}
        </td>
        <td>
          {this.props.product.task_type.task_type.name}
        </td>
        <td>
          <a href="#" style={{ color: '#B4593D' }} onClick={this.props.handleDownload.bind(this, this.props.product, "","")} >{this.props.product.total_count}</a>&nbsp;
        </td>
        <td>
          <a href="#" style={{ color: '#B4593D' }} onClick={this.props.handleDownload.bind(this, this.props.product, "completed","")} >{this.props.product.completed_tasks}</a>&nbsp;
        </td>
        <td>
         {this.props.product.total_trips_count}
        </td>
        <td>
         {this.props.product.perc_completed.toFixed(2) + " %"}
        </td>
        <td>
         <a href="#"  style={{ color: '#B4593D' }} onClick={this.props.handleDownload.bind(this, this.props.product, "assigned", "")} >{this.props.product.assigned_tasks} </a>&nbsp;
         {this.props.product.assigned_tasks > 0 ? (<i className="fas fa-download tipsy_tag img-responsive" title="Download" id="assigned" onClick={this.props.handleDownload.bind(this, this.props.product, "assigned", "xls")} style={{"color": "blue", "cursor": "pointer"}}/>) : null}
        </td>
        <td>
          <a href="#"  style={{ color: '#B4593D' }} onClick={this.props.handleDownload.bind(this, this.props.product, "in_progress", "")} >{this.props.product.in_progress_tasks} </a>&nbsp;
          {this.props.product.in_progress_tasks > 0 ? (<i className="fas fa-download tipsy_tag img-responsive" title="Download" onClick={this.props.handleDownload.bind(this, this.props.product, "in_progress", "xls")} style={{"color": "blue", "cursor": "pointer"}}/>) : null}
        </td>
      </tr>
    );
  }
}
