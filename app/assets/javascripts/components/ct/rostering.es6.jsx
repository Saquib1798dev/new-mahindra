class Rostering extends React.Component { 
  constructor(props) {
    super(props);
    this.state = {};
    this.state.groups = this.props.groups;
    this.state.group_id = this.props.group["group"]["id"];
    this.state.shifts = this.props.shifts;
    this.state.operators = this.props.operators;
    this.state.request = {url: window.location.href, method:"GET", body: null, id: "rostering"};
    this.options = {
      defaultView: 'week', // weekly view option
      useCreationPopup: true,
      useDetailPopup: true,
      taskView: false,
      scheduleView: this.state.operators.map(function(v) { return v["name"]; }),
      userTitles: this.state.operators,
      calendars: this.state.shifts,
      week: {startDayOfWeek: 1}
    };
  }

  componentDidMount(){
    calendar = new tui.Calendar('#calendar', this.options);
    last_calendar = new tui.Calendar('#last_calendar', {
      defaultView: 'week',
      taskView: false,
      scheduleView: this.state.operators.map(function(v) { return v["name"]; }),
      userTitles: this.state.operators.map(function(v){v.handlers = []; return v;}),
      calendars: this.state.shifts,
      week: {startDayOfWeek: 1},
      isReadOnly: this.state.is_read_only,
    });
    last_calendar.prev();
    this.getSchedule(calendar);
    this.getSchedule(last_calendar);
  }

  handleGroupSelect(group_id){   
    request = this.state.request;
    request.url = request.url.replace(/(\?|#|$).*/, "?group_id="+ group_id.value);
    this.setState({group_id: group_id})
    javascript:location.href = request.url;
  };

  getSchedule(tui_calendar){
    event.preventDefault();
    request = {url: "/uiapi/ct/rosterings/fetch_schedules" + "?group_id="+ $('#group_id :selected').val() + "&start="+ tui_calendar.getDateRangeStart()["_date"].toISOString() + "&end=" + tui_calendar.getDateRangeEnd()["_date"].toISOString(), method:"GET", id: "get_rostering"};
    fetchData = new FetchData(request);
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
          tui_calendar.clear();
          tui_calendar.createSchedules(response.body.schedules);
          console.log("Successfully fetched");
        }else{
          console.log(response.body.exception.message || 'Unable to fetch schedules');
       }
     })
     .catch(error => {
       console.log(error);
     });
  };

  handleClickNextButton(e){
    calendar.next();
    last_calendar.next();
    this.getSchedule(calendar);
    this.getSchedule(last_calendar);
  };

  handleClickPrevButton(e){
    calendar.prev();
    last_calendar.prev();
    this.getSchedule(calendar);
    this.getSchedule(last_calendar);
  };

  handleClickTodayButton(e){
    calendar.today();
    last_calendar.today();
    last_calendar.prev();
    this.getSchedule(calendar);
    this.getSchedule(last_calendar);
  };

  createSchedule(data){
    event.preventDefault();
    data["group_id"] = $('#group_id :selected').val();
    data["shift_id"] = data["calendarId"];
    rostering  = {};
    $.map(["group_id", "operator_assignment_id", "shift_id", "start", "end"], function(key){
      return  rostering[key] = data[key];
    });
    request = {url: "/uiapi/ct/rosterings", method:"POST", id: "create_rostering"};
    request.body = rostering;
    fetchData = new FetchData(request);
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
          data["start"] = new Date(Math.max(calendar.getDateRangeStart()["_date"], data["start"]));
          data["end"] = new Date(Math.min(calendar.getDateRangeEnd()["_date"], data["end"]));
          data["id"] = response.body.rostering.rostering.id
          calendar.createSchedules([data]);
          alertify.success("Successfully Created");
        }else{
          //response.body.exception.message
          alertify.alert('Create Schedule', response.body.message || 'Invalid schedule').set('onok', function(closeEvent){ window.location.reload()});
       }
     })
     .catch(error => {
       console.log(error);
     });
  };

  updateSchedule(data, old_end){
    event.preventDefault();
    schedule = calendar._controller.schedules.single(function(s){return s.id === data.schedule.id;});
    if(schedule && data.end._date.toFormattedString() === schedule.end._date.toFormattedString() && data.start._date.toFormattedString() === schedule.start._date.toFormattedString() && data.schedule.calendarId === schedule.calendarId){
      return;
    }
    data.schedule.start = data.start;
    data.schedule.end = data.end;
    data.schedule.shift_id = data.schedule.calendarId;
    rostering  = {};
    $.map(["group_id", "operator_assignment_id", "shift_id", "start", "end"], function(key){
      return  rostering[key] = data.schedule[key];
    });
    //if(schedule && schedule.start._date < data.schedule.start){
    if(schedule){
      old_end = old_end || schedule.end._date
      rostering["old_start"] = schedule.start._date > data.start._date ? data.start._date : schedule.start._date;
      rostering["old_end"] = old_end < data.end._date ? data.end._date : old_end;
    }
    request = {url: '/uiapi/ct/rosterings/' + rostering["operator_assignment_id"]  + "?group_id="+ $('#group_id :selected').val(), method:"PUT", id: "update_rostering"};
    request.body = rostering;
    fetchData = new FetchData(request);
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
          $.map(response.body.ids, function(id){
            schedule = calendar._controller.schedules.single(function(s){return s.id === id;});
            if(schedule){calendar.deleteSchedule(schedule.id, schedule.calendarId);calendar.deleteSchedule(schedule.id, schedule.calendarId);}
          });
          calendar.createSchedules(response.body.rostering);
          // data.schedule.start = response.body.rostering.start
          // data.schedule.end = response.body.rostering.end
          // calendar.updateSchedule(data.schedule.id, data.schedule.calendarId, data.schedule);
          alertify.success("Successfully Updated");
        }else{
          alertify.alert('Update Schedule', response.body.message || 'Invalid schedule').set('onok', function(closeEvent){ window.location.reload()});
       }
     })
     .catch(error => {
       console.log(error);
     });
  };

  deleteSchedule(data){
    event.preventDefault();
    data.schedule.shift_id = data.schedule.calendarId;
    rostering  = {};
    $.map(["group_id", "operator_assignment_id", "shift_id", "start", "end"], function(key){
      return  rostering[key] = data.schedule[key];
    });
    request = {url: "/uiapi/ct/rosterings/" + rostering["operator_assignment_id"] + "?group_id="+ $('#group_id :selected').val(), method:"DELETE", id: "update_rostering"};
    request.body = rostering;
    fetchData = new FetchData(request);
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) { 
          calendar.deleteSchedule(data.schedule.id, data.schedule.calendarId);
          schedule = calendar._controller.schedules.single(function(s){return s.id === data.schedule.id;});
          if(schedule){calendar.deleteSchedule(schedule.id, schedule.calendarId);}
          alertify.success("Successfully Removed");
        }else{
          alertify.alert('Delete Schedule', response.body.exception.message || 'Invalid schedule');
       }
     })
     .catch(error => {
       console.log(error);
     });
  };

  render() {
    return (
      <div className="Rostering">
        <h2>Rostering</h2>
        <div id="menu" style={{height: '60px'}}>
          <span id="menu-navi">
            <Chosen id="group_id" defaultVal={this.props.group["group"]["id"]} type="groups" items={this.props.groups} label={<b>Group: </b>} width="100px" onChange={this.handleGroupSelect.bind(this)} className="chosen pull-right"/>
            <button type="button" className="btn btn-default btn-sm move-today"  onClick={this.handleClickTodayButton.bind(this)}>Today</button>
            <button type="button" className="btn btn-default btn-sm prev-day" onClick={this.handleClickPrevButton.bind(this)}>
              <i className="calendar-icon fa fa-arrow-alt-circle-left fa-2x"></i>
            </button>
            <button type="button" className="btn btn-default btn-sm next-day" onClick={this.handleClickNextButton.bind(this)}>
              <i className="calendar-icon fa fa-arrow-alt-circle-right fa-2x" aria-hidden="true"></i>
            </button>
          </span>
          <span id="renderRange" className="render-range" style={{'fontSize':"24px", 'marginLeft':"15%"}}></span>
        </div>
        <div id="calendar"></div>
        <center><h3>Last Week Assignment</h3></center>
        <div id="last_calendar"></div>
      </div>
    );
  }
}

class RosteringSummary extends React.Component { 
  constructor(props) {
    super(props);
    this.state = {};
    this.state.groups = props.groups;
    this.state.group_id = props.group["group"]["id"];
    this.state.shifts = props.shifts;
    this.state.request = {url: window.location.href, method:"GET", body: null, id: "rostering_summary"};
    this.options = {
      defaultView: 'week', // weekly view option
      useCreationPopup: false,
      useDetailPopup: false,
      taskView: false,
      scheduleView: this.state.shifts.map(function(v) { return v["name"]; }),
      userTitles: this.state.shifts,
      week: {startDayOfWeek: 1},
      isReadOnly: true
    };
  }
  
  componentDidMount(){
    calendar = new tui.Calendar('#calendar', this.options);
    last_calendar = new tui.Calendar('#last_calendar', this.options);
    last_calendar.prev();
    this.getCountlist(calendar);
    this.getCountlist(last_calendar);
  }

  handleGroupSelect(group_id){   
    request = this.state.request;
    request.url = request.url.replace(/(\?|#|$).*/, "?group_id="+ group_id.value);
    this.setState({group_id: group_id})
    javascript:location.href = request.url;
  };

  getCountlist(tui_calendar){
    event.preventDefault();
    self = this;
    request = {url: "/uiapi/ct/rosterings/summary" + "?group_id="+ $('#group_id :selected').val() + "&start="+ tui_calendar.getDateRangeStart()["_date"].toISOString() + "&end=" + tui_calendar.getDateRangeEnd()["_date"].toISOString(), method:"GET", id: "get_rostering"};
    fetchData = new FetchData(request);
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
          self.setCountlist(tui_calendar, response.body.shift_wise_count);
          console.log("Successfully fetched");
        }else{
          console.log(response.body.exception.message || 'Unable to fetch schedules');
       }
     })
     .catch(error => {
       console.log(error);
     });
  };

  setCountlist(tui_calendar, data){
    this.state.shifts.map(function(shift){
      var shift_data = data.find(function(d_shift){ return d_shift.id == shift.id});
      if(shift_data){shift_data = shift_data["count"]}else{shift_data=[0,0,0,0,0,0,0]}
      var tr = $('.tui-full-calendar-' + shift.name.replace(new RegExp(' ', 'g'), '.') + '-right')
      if(tui_calendar._container_name === "last_calendar"){tr = tr.last();}else{tr = tr.first();}
      tr.children().children().first().children().toArray().forEach(function (td, i) {
        if(shift_data[i] > 0){
          td.innerHTML = ("<center style='color:blue'><b>" + shift_data[i] + "</b></center>");
        }else{
          td.innerHTML = ("<center>" + shift_data[i] + "</center>");
        }
      });
    });
  }


  handleClickNextButton(e){
    calendar.next();
    last_calendar.next();
    this.getCountlist(calendar);
    this.getCountlist(last_calendar);
  };

  handleClickPrevButton(e){
    calendar.prev();
    last_calendar.prev();
    this.getCountlist(calendar);
    this.getCountlist(last_calendar);
  };

  handleClickTodayButton(e){
    calendar.today();
    last_calendar.today();
    last_calendar.prev();
    this.getCountlist(calendar);
    this.getCountlist(last_calendar);
  };

  render() {
    return (
      <div className="RosteringSummary">
        <h2>Summary</h2>
        <div id="menu">
          <span id="menu-navi">
            <Chosen id="group_id" defaultVal={this.props.group["group"]["id"]} type="groups" items={this.props.groups} label={<b>Group: </b>} width="100px" onChange={this.handleGroupSelect.bind(this)} className="chosen pull-right"/>
          <button type="button" className="btn btn-default btn-sm move-today"  onClick={this.handleClickTodayButton.bind(this)}>Today</button>
            <button type="button" className="btn btn-default btn-sm prev-day" onClick={this.handleClickPrevButton.bind(this)}>
              <i className="calendar-icon fa fa-arrow-alt-circle-left fa-2x"></i>
            </button>
            <button type="button" className="btn btn-default btn-sm next-day" onClick={this.handleClickNextButton.bind(this)}>
              <i className="calendar-icon fa fa-arrow-alt-circle-right fa-2x" aria-hidden="true"></i>
            </button>
          </span>
          <span id="renderRange" className="render-range" style={{'fontSize':"24px", 'marginLeft':"15%"}}></span>
        </div>
        <div id="calendar"></div>
        <center><h3>Last Week Assignment</h3></center>
        <div id="last_calendar"></div>
      </div>
    );
  }
}
