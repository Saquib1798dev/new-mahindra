<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="html" />

  <xsl:template match="vehicle-availability">
    <style type="text/css">
      @media print{@page {size: landscape}}

      .page
      {
      -webkit-transform: rotate(-90deg);
      -moz-transform:rotate(-90deg);
      filter:progid:DXImageTransform.Microsoft.BasicImage(rotation=3);
      }
      .table, td, th
      {
      font-family: Calibri, Arial, sans-serif;
      font-size: 9.0pt;
      white-space: nowrap;
      }
      .header
      {
      font-size: 16.0pt;
      font-weight: bold;
      text-align: center;
      }
      .facility
      {
      font-size: 12.0pt;
      text-align: center;
      }
      .collection
      {
      font-size: 10.0pt;
      text-align: center;
      font-weight: bold;
      text-decoration: underline;
      }
      .separator
      {
      width:50px;
      }
    </style>
    <table class="invisible_table" width="100%" style="padding-left:500px">
      <tr>
        <td align="center">
          <table class="invisible_table" width="100%">
            <tr>
              <td>&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;
                &#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;                
              </td>
              <td align="center">
                
                <xsl:apply-templates mode="details" select="."/>
              </td>
              <td class="separator">
                &#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;
                &#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;
                &#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;&#xa0;
              </td>
              <td align="center">
                <xsl:apply-templates mode="details" select="."/>
              </td>
            </tr>
          </table>
        </td>
      </tr>
    </table>
  </xsl:template>

  <xsl:template match="*" mode="details">
    <table class="invisible_table">
      <tr>
        <td colspan="4" class="header">
          Mahindra Logistics Limited
        </td>
      </tr>
      <tr>
        <td colspan="4" class="facility">
          MLL DOLVI
        </td>
      </tr>
      <tr>
        <td colspan="4" style="text-align: center;">
          C/o. JSW Wadhkal, Pen - 402107
        </td>
      </tr>
      <tr>
        <td colspan="4" class="collection">
          Collection Memo
        </td>
      </tr>
      <tr>
        <td />
        <td />
        <td>
          Sr. No.
        </td>
        <td>
          <xsl:value-of select="id" />
        </td>
      </tr>
      <tr>
        <td />
        <td />
        <td>
          Date
        </td>
        <td>
          <xsl:value-of select="checkin-time" />
        </td>
      </tr>
      <tr>
        <td>
          To
        </td>
        <td />
        <td />
        <td />
      </tr>
      <tr>
        <td>
          <!--M/s JSW Steel Ltd.-->
          <xsl:value-of select="available-at-facility-name" />
        </td>
        <td />
        <td />
        <td />
      </tr>
      <tr>
        <td>
          Geetapuram Dolvi Pen Raigad
        </td>
        <td />
        <td />
        <td />
      </tr>
      <tr>
        <td colspan="4">
          &#160;
        </td>
      </tr>
      <tr>
        <td>
          D. O. No.
        </td>
        <td>
          <xsl:value-of select="ref1" />
        </td>
        <td />
        <td />
      </tr>
      <tr>
        <td>
          PARTY NAME
        </td>
        <td>
          <xsl:value-of select="ref2" />
        </td>
        <td />
        <td />
      </tr>
      <tr>
        <td>
          DESTINATION
        </td>
        <td>
          <xsl:value-of select="ref3" />
        </td>
        <td />
        <td />
      </tr>
      <tr>
        <td>
          MATERIAL
        </td>
        <td>
          <xsl:value-of select="ref4" />
        </td>
        <td />
        <td />
      </tr>
      <tr>
        <td>
          BA NAME
        </td>
        <td>
          <xsl:value-of select="service-provider-name" />
        </td>
        <td />
        <td />
      </tr>
      <tr>
        <td>
          TRUCK NUMBER
        </td>
        <td>
          <xsl:value-of select="vehicle-number" />
        </td>
        <td />
        <td />
      </tr>
      <tr>
        <td>
          DRIVER NAME
        </td>
        <td>
          <xsl:value-of select="driver-name" />
        </td>
        <td />
        <td />
      </tr>
      <tr>
        <td>
          WEIGHT
        </td>
        <td>
          <xsl:value-of select="ref5" />
        </td>
        <td />
        <td />
      </tr>
      <tr>
        <td>
          LICENSE NO
        </td>
        <td>
          <xsl:value-of select="driver-license-number" />
        </td>
        <td />
        <td />
      </tr>
      <tr>
        <td>
          DRIVER MOBILE NO
        </td>
        <td>
          <xsl:value-of select="driver-mobile-number" />
        </td>
        <td />
        <td />
      </tr>
      <tr>
        <td>
          MODEL NO
        </td>
        <td>
          <xsl:value-of select="model-number" />
        </td>
        <td />
        <td />
      </tr>
      <tr>
        <td>
          TYRE NO
        </td>
        <td>
          <xsl:value-of select="tyre-number" />
        </td>
        <td />
        <td />
      </tr>
      <tr>
        <td colspan="4">
          &#160;
        </td>
      </tr>
      <tr>
        <td colspan="4">
          Kindly load your consignment in our said truck accordingly and oblige
        </td>
      </tr>
      <tr>
        <td colspan="4">
          &#160;
        </td>
      </tr>
      <tr>
        <td>
          Thanking you !
        </td>
        <td />
        <td colspan="2">
          For Mahindra Logistics Limited
        </td>
      </tr>
      <tr>
        <td colspan="4">
          &#160;
        </td>
      </tr>
    </table>
  </xsl:template>

</xsl:stylesheet>
