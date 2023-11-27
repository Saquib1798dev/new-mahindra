<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0">
  <xsl:template match="/">
    <ENVELOPE>
      <HEADER>
        <TALLYREQUEST>Import Data</TALLYREQUEST>
      </HEADER>
      <BODY>
        <IMPORTDATA>
          <REQUESTDESC>
            <REPORTNAME>Vouchers</REPORTNAME>
            <STATICVARIABLES>
              <SVCURRENTCOMPANY>
                <xsl:value-of select="/invoice/vendor-id"/>
              </SVCURRENTCOMPANY>
            </STATICVARIABLES>
          </REQUESTDESC>
          <REQUESTDATA>
            <TALLYMESSAGE xmlns:UDF="TallyUDF">
              <VOUCHER REMOTEID="" VCHTYPE="SERVICE" ACTION="Create">
                <!-- REMOTEID same as GUID -->
                <ISOPTIONAL>No</ISOPTIONAL>
                <USEFORGAINLOSS>No</USEFORGAINLOSS>
                <USEFORCOMPOUND>No</USEFORCOMPOUND>
                <VOUCHERTYPENAME>SERVICE</VOUCHERTYPENAME>
                <DATE>
                  <xsl:value-of select="translate(substring(/invoice/invoice-date,1,10), '-', '')"/>
                </DATE>
                <EFFECTIVEDATE>
                  <xsl:value-of select="translate(substring(/invoice/invoice-date,1,10), '-', '')"/>
                </EFFECTIVEDATE>
                <ISCANCELLED>No</ISCANCELLED>
                <USETRACKINGNUMBER>No</USETRACKINGNUMBER>
                <ISPOSTDATED>No</ISPOSTDATED>
                <ISINVOICE>No</ISINVOICE>
                <DIFFACTUALQTY>No</DIFFACTUALQTY>
                <VOUCHERNUMBER>
                  <xsl:value-of select="/invoice/shipx-reference"/>
                </VOUCHERNUMBER>
                <PARTYLEDGERNAME>
                  <xsl:value-of select="/invoice/customer-id"/>
                </PARTYLEDGERNAME>
                <NARRATION>Bill for <xsl:value-of select="substring(/invoice/invoice-date,1,7)"/></NARRATION>
                <ASPAYSLIP>No</ASPAYSLIP>
                <GUID>
                  <!-- some uniq id? -->
                </GUID>
                <ALTERID>
                  <!-- some user id -->
                </ALTERID>
                <ALLLEDGERENTRIES.LIST>
                  <REMOVEZEROENTRIES>No</REMOVEZEROENTRIES>
                  <ISDEEMEDPOSITIVE>Yes</ISDEEMEDPOSITIVE>
                  <LEDGERFROMITEM>No</LEDGERFROMITEM>
                  <LEDGERNAME>
                    <xsl:value-of select="/invoice/customer-id"/>
                  </LEDGERNAME>
                  <AMOUNT>-<xsl:value-of select="/invoice/total-charge"/></AMOUNT>
                </ALLLEDGERENTRIES.LIST>
                <xsl:for-each select="/invoice/charges/*">
                  <ALLLEDGERENTRIES.LIST>
                    <REMOVEZEROENTRIES>No</REMOVEZEROENTRIES>
                    <ISDEEMEDPOSITIVE>No</ISDEEMEDPOSITIVE>
                    <LEDGERFROMITEM>No</LEDGERFROMITEM>
                    <LEDGERNAME>
                      <xsl:value-of select="display-name"/>
                    </LEDGERNAME>
                    <AMOUNT>
                      <xsl:value-of select="amount"/>
                    </AMOUNT>
                  </ALLLEDGERENTRIES.LIST>
                </xsl:for-each>
              </VOUCHER>
            </TALLYMESSAGE>
          </REQUESTDATA>
        </IMPORTDATA>
      </BODY>
    </ENVELOPE>
  </xsl:template>
</xsl:stylesheet>
