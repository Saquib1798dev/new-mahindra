<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="html"/>

  <xsl:template match="/challan">
    <xsl:apply-templates mode="first-page" select="."/>

    <style>

      .first
      {
      padding: 0px 10px 0px 10px;
      border: 1px solid #DEDDDD;
      <!--margin-right: 10px;-->
      font-size: 8pt;
      width:100%;
      }
    </style>
  </xsl:template>

  <xsl:template match="*" mode="first-page" >
    <div class="first">
      <table class="invisible_table" style="width:100%">
        <tr>
          <td style=" float: left">
            <center>
              <img src = "{logo}" width="200px" height="75px"></img>
            </center>
          </td>
          <td style="vertical-align: bottom; font-size: 20px;">

          </td>
          <td style="width:40%;">

          </td>
          <td style="vertical-align: middle; width:20%;">
          </td>
        </tr>
        <tr>
          <td style="vertical-align: bottom; font-size: 16pt; border-top: 1px solid #DEDDDD; border-bottom: 1px solid #DEDDDD;" colspan="4">
            <center>
              <b>
                Vehicle Hire Contract
              </b>
            </center>
          </td>
        </tr>
      </table>
      <table class="invisible_table" style="width:100%"  cellpadding="0" cellspacing="0">
        <tr><td>&nbsp;</td><td>&nbsp;</td><td>&nbsp;</td><td>&nbsp;</td></tr>
        <tr><td style='width:25%;'><b>VHC # :</b></td><td style='width:25%;'><xsl:value-of select='number'/></td><td style='width:25%;'><b>Date:</b></td><td style='width:25%;'><xsl:value-of select='created-at'/></td></tr>
        <tr><td style='width:25%;'><b>Procured For :</b></td><td style='width:25%;'><xsl:value-of select='original-requestable-number'/></td><td style='width:25%;'><b>Pickup Expected:</b></td><td style='width:25%;'><xsl:value-of select='pickup-expected-at'/></td></tr>
        <tr><td style='width:25%;'><b>Hired By : </b></td><td style='width:25%;'><xsl:value-of select='shipper-name'/></td></tr>
        <tr><td style='width:25%;'><b>Origin :</b></td><td style='width:25%;'><xsl:value-of select='consignor-city'/></td><td style='width:25%;'><b>Destination :</b></td><td style='width:25%;'><xsl:value-of select='consignee-city'/></td></tr>
        <tr><td style='width:25%;'><b>Vehicle Number :</b></td><td style='width:25%;'><xsl:value-of select='vehicle-number'/></td><td style='width:25%;'><b>Engine # :</b></td><td style='width:25%;'><xsl:value-of select='engine-number'/></td></tr>
        <tr><td style='width:25%;'><b>Vehicle Type :</b></td><td style='width:25%;'><xsl:value-of select='truck-category'/></td><td style='width:25%;'><b>Truck Max Weight :</b></td><td style='width:25%;'><xsl:if test="operation-summary/truck-max-weight != ''"><xsl:value-of select='operation-summary/truck-max-weight'/> Tons</xsl:if></td></tr>
        <tr><td style='width:25%;'><b>Chasis # :</b></td><td style='width:25%;'><xsl:value-of select='chasis-number'/></td><td style='width:25%;'><b>Permit # :</b></td><td style='width:25%;'><xsl:value-of select='permit-number'/></td></tr>
        <tr><td style='width:25%;'><b>Insurance # :</b></td><td style='width:25%;'><xsl:value-of select='insurance-number'/></td><td style='width:25%;'><b>Insurance with :</b></td><td style='width:25%;'><xsl:value-of select='insurance-with'/></td></tr>
        <tr><td style='width:25%;'><b>Driver Name :</b></td><td style='width:25%;'><xsl:value-of select='driver-name'/></td><td style='width:25%; border-top: 1px solid #dedddd; border-left: 1px solid #dedddd;'><b>Freight Charge :</b></td><td style='width:25%; border-top: 1px solid #dedddd;'><div style='width:90%; text-align:right;'><xsl:value-of select='charges/freight-charge'/></div></td></tr>
        <tr><td style='width:25%;'><b>Licence # :</b></td><td style='width:25%;'><xsl:value-of select='driver1-license-number'/></td><td style='width:25%; border-left: 1px solid #dedddd;'><b>Other Charges :</b></td><td style='width:25%;'><div style='width:90%; text-align:right;'><xsl:value-of select='other-charge'/></div></td></tr>
        <tr><td style='width:25%;'><b>Phone # :</b></td><td style='width:25%;'><xsl:value-of select='driver-mobile-number'/></td><td style='width:25%; border-left: 1px solid #dedddd;'><b>Total Charges :</b></td><td style='width:25%;'><div style='width:90%; text-align:right;'><xsl:value-of select='total-charge'/></div></td></tr>
        <tr><td style='width:25%;'><b>Driver2/Escort Name :</b></td><td style='width:25%;'><xsl:value-of select='driver2-name'/></td><td style='width:25%; border-top: 1px solid #dedddd; border-left: 1px solid #dedddd;'><b>Advance Hire Amount :</b></td><td style='width:25%; border-top: 1px solid #dedddd;'><div style='width:90%; text-align:right;'><xsl:value-of select='advance-hire-amount'/></div></td></tr>
        <tr><td style='width:25%;'><b>Licence # :</b></td><td style='width:25%;'><xsl:value-of select='driver2-license-number'/></td><td style='width:25%; border-left: 1px solid #dedddd;'><b>Total Payment Released :</b></td><td style='width:25%;'><div style='width:90%; text-align:right;'><xsl:value-of select='total-advance-paid'/></div></td></tr>
        <tr><td style='width:25%;'><b>Phone # :</b></td><td style='width:25%;'><xsl:value-of select='driver2-mobile-number'/></td><td style='width:25%; border-top: 1px solid #dedddd; border-left: 1px solid #dedddd;'><b>Balance Payable :</b></td><td style='width:25%; border-top: 1px solid #dedddd;'><div style='width:90%; text-align:right;'><xsl:value-of select='total-balance-payable'/></div></td></tr>
        <tr><td>&nbsp;</td><td>&nbsp;</td><td style='border-left: 1px solid #dedddd;'>&nbsp;</td><td>&nbsp;</td></tr>
      </table>
      <div class="clear"></div>
    </div>
  </xsl:template>
</xsl:stylesheet>
