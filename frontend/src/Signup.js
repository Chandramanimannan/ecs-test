import React, { useState } from 'react';
import axios from 'axios';
import { Link, useNavigate } from 'react-router-dom';
import API_BASE_URL from './config';

function Signup() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [passwordConfirmation, setPasswordConfirmation] = useState('');
  const [message, setMessage] = useState('');
  const navigate = useNavigate();

  const handleSignup = async (e) => {
    e.preventDefault();
    try {
      await axios.post(`${API_BASE_URL}/signup`, {
        email, password, password_confirmation: passwordConfirmation
      });
      setMessage('Signup successful! Redirecting to login...');
      setTimeout(() => navigate('/login'), 2000);
    } catch (err) {
  let errorMsg = 'Signup failed: ';
  if (err.response && err.response.data && err.response.data.error) {
    errorMsg += err.response.data.error;
  } else if (err.message) {
    errorMsg += err.message;
  } else {
    errorMsg += 'Unknown error';
  }
  setMessage(errorMsg);
}

  };

  return (
    <div className="auth-container">
      <form onSubmit={handleSignup} className="auth-form">
        <h2>Sign Up</h2>
        <input 
          type="email" 
          value={email} 
          onChange={e => setEmail(e.target.value)} 
          placeholder="Email" 
          required 
          className="form-input"
        />
        <input 
          type="password" 
          value={password} 
          onChange={e => setPassword(e.target.value)} 
          placeholder="Password" 
          required 
          className="form-input"
        />
        <input 
          type="password" 
          value={passwordConfirmation} 
          onChange={e => setPasswordConfirmation(e.target.value)} 
          placeholder="Confirm Password" 
          required 
          className="form-input"
        />
        <button type="submit" className="form-button">Sign Up</button>
        {message && <div className={`message ${message.includes('successful') ? 'success' : 'error'}`}>{message}</div>}
        <div className="auth-links">
          <p>Already have an account? <Link to="/login">Login</Link></p>
          <Link to="/">← Back to Home</Link>
        </div>
      </form>
    </div>
  );
}

export default Signup;
