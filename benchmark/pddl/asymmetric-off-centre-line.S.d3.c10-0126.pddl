(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 person10 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 8)
         (= (citythreat city2) 10)
         (= (citythreat city3) 9)
         (= (citythreat city4) 10)
         (= (citythreat city5) 7)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 1172)
         (route city0 city1)
         (= (timeTerre city1 city0) 1172)
         (route city1 city0)
         (= (timeTerre city6 city1) 2092)
         (route city6 city1)
         (= (timeTerre city1 city6) 2092)
         (route city1 city6)
         (= (timeTerre city1 city2) 3049)
         (route city1 city2)
         (= (timeTerre city1 city3) 1950)
         (route city1 city3)
         (= (timeTerre city1 city4) 942)
         (route city1 city4)
         (= (timeTerre city1 city5) 288)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 2634)
         (route city0 city2)
         (= (timeTerre city2 city0) 2634)
         (route city2 city0)
         (= (timeTerre city6 city2) 3153)
         (route city6 city2)
         (= (timeTerre city2 city6) 3153)
         (route city2 city6)
         (= (timeTerre city2 city1) 3049)
         (route city2 city1)
         (= (timeTerre city2 city3) 1099)
         (route city2 city3)
         (= (timeTerre city2 city4) 2107)
         (route city2 city4)
         (= (timeTerre city2 city5) 3337)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 1670)
         (route city0 city3)
         (= (timeTerre city3 city0) 1670)
         (route city3 city0)
         (= (timeTerre city6 city3) 2406)
         (route city6 city3)
         (= (timeTerre city3 city6) 2406)
         (route city3 city6)
         (= (timeTerre city3 city1) 1950)
         (route city3 city1)
         (= (timeTerre city3 city2) 1099)
         (route city3 city2)
         (= (timeTerre city3 city4) 1008)
         (route city3 city4)
         (= (timeTerre city3 city5) 2238)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 1053)
         (route city0 city4)
         (= (timeTerre city4 city0) 1053)
         (route city4 city0)
         (= (timeTerre city6 city4) 2027)
         (route city6 city4)
         (= (timeTerre city4 city6) 2027)
         (route city4 city6)
         (= (timeTerre city4 city1) 942)
         (route city4 city1)
         (= (timeTerre city4 city2) 2107)
         (route city4 city2)
         (= (timeTerre city4 city3) 1008)
         (route city4 city3)
         (= (timeTerre city4 city5) 1230)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 1345)
         (route city0 city5)
         (= (timeTerre city5 city0) 1345)
         (route city5 city0)
         (= (timeTerre city6 city5) 2193)
         (route city6 city5)
         (= (timeTerre city5 city6) 2193)
         (route city5 city6)
         (= (timeTerre city5 city1) 288)
         (route city5 city1)
         (= (timeTerre city5 city2) 3337)
         (route city5 city2)
         (= (timeTerre city5 city3) 2238)
         (route city5 city3)
         (= (timeTerre city5 city4) 1230)
         (route city5 city4)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         (at person7 city0)
         (at person8 city0)
         (at person9 city0)
         (at person10 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at person4 city6)
         (at person5 city6)
         (at person6 city6)
         (at person7 city6)
         (at person8 city6)
         (at person9 city6)
         (at person10 city6)
         (at plane1 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 1172 2634 1670 1053 1345 
; Durations (C_G side) : 
; 2092 3153 2406 2027 2193 
; Costs : 
; 8 10 9 10 7 
; Central flights : 
; 0 3049 1950 942 288 
; 3049 0 1099 2107 3337 
; 1950 1099 0 1008 2238 
; 942 2107 1008 0 1230 
; 288 3337 2238 1230 0 