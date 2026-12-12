(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 - person
            city0 city1 city2 city3 city4 city5 city6 city7 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 704)
         (= (citythreat city2) 2)
         (= (citythreat city3) 297)
         (= (citythreat city4) 655)
         (= (citythreat city5) 712)
         (= (citythreat city6) 440)
         (= (citythreat city7) 0)
         
; city1
         (= (timeTerre city0 city1) 127)
         (route city0 city1)
         (= (timeTerre city1 city0) 127)
         (route city1 city0)
         (= (timeTerre city7 city1) 215)
         (route city7 city1)
         (= (timeTerre city1 city7) 215)
         (route city1 city7)
         (= (timeTerre city1 city2) 411)
         (route city1 city2)
         (= (timeTerre city1 city3) 186)
         (route city1 city3)
         (= (timeTerre city1 city4) 52)
         (route city1 city4)
         (= (timeTerre city1 city5) 53)
         (route city1 city5)
         (= (timeTerre city1 city6) 276)
         (route city1 city6)
         
; city2
         (= (timeTerre city0 city2) 347)
         (route city0 city2)
         (= (timeTerre city2 city0) 347)
         (route city2 city0)
         (= (timeTerre city7 city2) 388)
         (route city7 city2)
         (= (timeTerre city2 city7) 388)
         (route city2 city7)
         (= (timeTerre city2 city1) 411)
         (route city2 city1)
         (= (timeTerre city2 city3) 597)
         (route city2 city3)
         (= (timeTerre city2 city4) 463)
         (route city2 city4)
         (= (timeTerre city2 city5) 358)
         (route city2 city5)
         (= (timeTerre city2 city6) 135)
         (route city2 city6)
         
; city3
         (= (timeTerre city0 city3) 283)
         (route city0 city3)
         (= (timeTerre city3 city0) 283)
         (route city3 city0)
         (= (timeTerre city7 city3) 332)
         (route city7 city3)
         (= (timeTerre city3 city7) 332)
         (route city3 city7)
         (= (timeTerre city3 city1) 186)
         (route city3 city1)
         (= (timeTerre city3 city2) 597)
         (route city3 city2)
         (= (timeTerre city3 city4) 134)
         (route city3 city4)
         (= (timeTerre city3 city5) 239)
         (route city3 city5)
         (= (timeTerre city3 city6) 462)
         (route city3 city6)
         
; city4
         (= (timeTerre city0 city4) 165)
         (route city0 city4)
         (= (timeTerre city4 city0) 165)
         (route city4 city0)
         (= (timeTerre city7 city4) 239)
         (route city7 city4)
         (= (timeTerre city4 city7) 239)
         (route city4 city7)
         (= (timeTerre city4 city1) 52)
         (route city4 city1)
         (= (timeTerre city4 city2) 463)
         (route city4 city2)
         (= (timeTerre city4 city3) 134)
         (route city4 city3)
         (= (timeTerre city4 city5) 105)
         (route city4 city5)
         (= (timeTerre city4 city6) 328)
         (route city4 city6)
         
; city5
         (= (timeTerre city0 city5) 103)
         (route city0 city5)
         (= (timeTerre city5 city0) 103)
         (route city5 city0)
         (= (timeTerre city7 city5) 202)
         (route city7 city5)
         (= (timeTerre city5 city7) 202)
         (route city5 city7)
         (= (timeTerre city5 city1) 53)
         (route city5 city1)
         (= (timeTerre city5 city2) 358)
         (route city5 city2)
         (= (timeTerre city5 city3) 239)
         (route city5 city3)
         (= (timeTerre city5 city4) 105)
         (route city5 city4)
         (= (timeTerre city5 city6) 223)
         (route city5 city6)
         
; city6
         (= (timeTerre city0 city6) 221)
         (route city0 city6)
         (= (timeTerre city6 city0) 221)
         (route city6 city0)
         (= (timeTerre city7 city6) 281)
         (route city7 city6)
         (= (timeTerre city6 city7) 281)
         (route city6 city7)
         (= (timeTerre city6 city1) 276)
         (route city6 city1)
         (= (timeTerre city6 city2) 135)
         (route city6 city2)
         (= (timeTerre city6 city3) 462)
         (route city6 city3)
         (= (timeTerre city6 city4) 328)
         (route city6 city4)
         (= (timeTerre city6 city5) 223)
         (route city6 city5)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         
)
(:goal (and 
         (at person1 city7)
         (at person2 city7)
         (at person3 city7)
         (at plane1 city7)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 127 347 283 165 103 221 
; Durations (C_G side) : 
; 215 388 332 239 202 281 
; Costs : 
; 704 2 297 655 712 440 
; Central flights : 
; 0 411 186 52 53 276 
; 411 0 597 463 358 135 
; 186 597 0 134 239 462 
; 52 463 134 0 105 328 
; 53 358 239 105 0 223 
; 276 135 462 328 223 0 