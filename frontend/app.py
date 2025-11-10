import streamlit as st
import requests
import time

st.title("Codebase Genius")
url = st.text_input("GitHub URL")
if st.button("Generate Docs"):
    with st.spinner("Analyzing..."):
        resp = requests.post("http://localhost:8080/generate_docs", json={"github_url": url})
        if resp.json().get("success"):
            st.success("Done!")
            st.markdown(resp.json()["documentation"])
            st.download_button("Download", resp.json()["documentation"], "docs.md")
        else:
            st.error(resp.json().get("error"))