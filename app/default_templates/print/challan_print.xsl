<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="html"/>
  <xsl:template match="/challan">
    <div class="first" style="width:120%;">

    <table class="invisible_table" style="width:100%">
      <tr>
        <td style="vertical-align: bottom; font-size: 16pt; border-top: 1px solid #DEDDDD; border-bottom: 1px solid #DEDDDD;" colspan="4">
          <center><b> <xsl:value-of select='shipper-name'/> </b></center>
          <center> VEHICLE HIRE CONTRACT(VHC) </center>
        </td>
      </tr>
    </table>

    <table class="table table-bordered">
    <tbody>
      <tr>
        <td colspan="2"> VHC Number </td>
        <td><b> <xsl:value-of select='number'/> </b></td>
        <td colspan="2"> VHC Date </td>
        <td colspan="2"><b> <xsl:value-of select='created-at'/> </b></td>
        <td colspan="3"> Trip/LR Number </td>
        <td><b> <xsl:value-of select='requestable-number'/> </b></td>
      </tr>
      <tr>
        <td colspan="2"> Route Name </td>
        <td colspan="9"><b> <xsl:value-of select='operation-summary/display-lane-name'/> </b></td>
      </tr>
      <tr>
        <td colspan="2"> Origin </td>
        <td><b> <xsl:value-of select='consignor-city'/> </b></td>
        <td colspan="2"> Destination </td>
        <td colspan="2"><b> <xsl:value-of select='consignee-city'/> </b></td>
        <td colspan="2"> Page </td>
        <td colspan="2"></td>
      </tr>
      <tr>
        <td colspan="11"></td>
      </tr>

      <tr>
          <td style="vertical-align: bottom; font-size: 16pt; border-top: 1px solid #DEDDDD; border-bottom: 1px solid #DEDDDD;" colspan="11">
          <center><b> Operation Summary </b></center>
          </td>
      </tr>
      <tr>
        <td colspan="2"> Vendor Code </td>
        <td colspan="3"><b> <xsl:value-of select='operation-summary/vendor-code'/> </b></td>
        <td colspan="3"> Vendor Name</td>
        <td colspan="4"><b> <xsl:value-of select='operation-summary/vendor-name'/> </b></td>
      </tr>
      <tr>
        <td colspan="2"> Vendor Address </td>
        <td colspan="11"><b> <xsl:value-of select='operation-summary/vendor-address'/> </b></td>
      </tr>
      <tr>
        <td colspan="2"> Vehicle Number </td>
        <td colspan="3"><b> <xsl:value-of select='operation-summary/vehicle-number'/> </b></td>
        <td colspan="3"> Vehicle Type </td>
        <td colspan="3"><b> <xsl:value-of select='truck-category'/> </b></td>
      </tr>
      <tr>
        <td colspan="2"> Engine No </td>
        <td colspan="3"><b> <xsl:value-of select='operation-summary/engine-number'/> </b></td> 
        <td colspan="3"> Chassis No </td>
        <td colspan="3"><b> <xsl:value-of select='chasis-number'/> </b></td>
      </tr>
      <tr>
        <td colspan="2"> Vehicle Pay Load </td>
        <td colspan="2"><b> <xsl:value-of select='operation-summary/truck-max-weight'/> </b></td>
        <td colspan="2"> Total Weight </td>
        <td colspan="2"><b> <xsl:value-of select='operation-summary/truck-weight-in-tonnes'/> </b></td>
        <td colspan="2"> Capacity Utilisation(%) </td>
        <td colspan="2"><b> <xsl:value-of select='operation-summary/weight-utilization-percentage'/> </b></td>
      </tr>
      <tr>
        <td colspan="2"></td>
        <td colspan="3"> Name </td>
        <td colspan="3"> License Number </td>
        <td colspan="3"> Mobile No </td>
      </tr>
      <tr>
        <td colspan="2"> Driver-1 </td>
        <td colspan="3"><b> <xsl:value-of select='driver-name'/> </b></td>
        <td colspan="3"><b> <xsl:value-of select='driver1-license-number'/> </b></td>
        <td colspan="3"><b> <xsl:value-of select='driver-mobile-number'/> </b></td>
      </tr>
      <tr>
        <td colspan="2"> Driver-2 </td>
        <td colspan="3"><b> <xsl:value-of select='driver2-name'/> </b></td>
        <td colspan="3"><b> <xsl:value-of select='driver2-license-number'/> </b></td>
        <td colspan="3"><b> <xsl:value-of select='driver2-mobile-number'/> </b></td>
      </tr>
      <tr>
        <td colspan="11"></td>
      </tr>


      <tr>
          <td style="vertical-align: bottom; font-size: 16pt; border-top: 1px solid #DEDDDD; border-bottom: 1px solid #DEDDDD;" colspan="11">
          <center><b> Contract Details </b></center>
          </td>
      </tr>
      <tr>
        <td colspan="2"> Contract Amount </td>
        <td colspan="2"><b> <xsl:value-of select='charges/freight-charge'/> </b></td>
        <td colspan="2"> Other Amount </td>
        <td colspan="1"><b> <xsl:value-of select='other-charge'/> </b></td>
        <td colspan="2"> Total Amount </td>
        <td colspan="2"><b> <xsl:value-of select='total-charge'/> </b></td>
      </tr>
      <tr>
        <td colspan="2"> Advance Amount </td>
        <td colspan="2"><b> <xsl:value-of select='operation-summary/total-advance-paid'/> </b></td>
        <td colspan="2"> Balance Amount </td>
        <td colspan="5"><b> <xsl:value-of select='operation-summary/total-balance-payable'/> </b></td>
      </tr>
      <tr>
        <td colspan="11"></td>
      </tr>

      <tr>
          <td style="vertical-align: bottom; font-size: 16pt; border-top: 1px solid #DEDDDD; border-bottom: 1px solid #DEDDDD;" colspan="11">
          <center><b> Movement Summary </b></center>
          </td>
      </tr>
      <tr>
        <td rowspan="2"> Location </td>
        <td colspan="2"> Arrival </td>
        <td colspan="2"> Departure </td>
        <td> Scheduled Run Time </td>
        <td> Actual Run Time </td>
        <td> Seal No.(IN) </td>
        <td colspan="3"> Seal No.(OUT) </td>
      </tr>
      <tr>
        <td> Date </td>
        <td> Time </td>
        <td> Date </td>
        <td> Time </td>
        <td></td>
        <td></td>
        <td></td>
        <td colspan="3"></td>
      </tr>
      <tr>
        <td style="height: 15px; overflow:hidden;"></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td colspan="3"></td>
      </tr>
      <tr>
        <td style="height: 15px; overflow:hidden;"></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td colspan="3"></td>
      </tr>
      <tr>
        <td style="height: 15px; overflow:hidden;"></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td colspan="3"></td>
      </tr>
      <tr>
        <td colspan="11"></td>
      </tr>

      <tr>
        <td style="vertical-align: bottom; font-size: 16pt; border-top: 1px solid #DEDDDD; border-bottom: 1px solid #DEDDDD;" colspan="11">
        <center><b> Load Details </b></center>
        </td>
      </tr>
      <tr>
        <td> Sr.No </td>
        <td colspan="2"> Manifest No </td>
        <td colspan="2"> MF Date </td>
        <td> Origin </td>
        <td> Destination </td>
        <td> Total C/Notes </td>
        <td> Total Pkgs </td>
        <td colspan="2"> Total Weight </td>
      </tr>
      <xsl:for-each select="operation-summary/sub-manifests/sub-manifest">
        <tr>
          <td><b> <xsl:value-of select='sno'/> </b></td>
          <td colspan="2"><b> <xsl:value-of select='no'/> </b></td>
          <td colspan="2"><b> <xsl:value-of select='date'/> </b></td>
          <td><b> <xsl:value-of select='origin'/> </b></td>
          <td><b> <xsl:value-of select='destination'/> </b></td>
          <td><b> <xsl:value-of select='lrs'/> </b></td>
          <td><b> <xsl:value-of select='pkgs'/> </b></td>
          <td colspan="2"><b> <xsl:value-of select='weight'/> </b></td>
        </tr>
      </xsl:for-each>


      <tr>
        <td colspan="11"></td>
      </tr>
      <tr>
        <td rowspan="2"> Location </td>
        <td colspan="2"> Prepared by </td>
        <td colspan="2"> Approved by </td>
        <td colspan="2"> Driver </td>
        <td colspan="4" rowspan="2"> Remarks </td>
      </tr>
      <tr>
        <td> Name </td>
        <td> Signature </td>
        <td> Name </td>
        <td> Signature </td>
        <td> Name </td>
        <td> Signature </td>
      </tr>
      <tr>
        <td style="height: 15px; overflow:hidden;"></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td colspan="4"></td>
      </tr>
      <tr>
        <td style="height: 15px; overflow:hidden;"></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td colspan="4"></td>
      </tr>
      <tr>
        <td style="height: 15px; overflow:hidden;"></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td colspan="4"></td>
      </tr>
      <tr>
        <td style="height: 15px; overflow:hidden;"></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td></td>
        <td colspan="4"></td>
      </tr>

      <div class="clear"></div>

    </tbody>
    </table>

      <div class="clear"></div>
    </div>

    <style>
      .first
      {
        padding: 0px 10px 0px 10px;
        border: 1px solid #DEDDDD;
        <!--margin-right: 10px;-->
        font-size: 8pt;
        width:100%;
      }
      td{
        border: 1px solid #dedddd;
      }
    </style>
  </xsl:template>
  </xsl:stylesheet>